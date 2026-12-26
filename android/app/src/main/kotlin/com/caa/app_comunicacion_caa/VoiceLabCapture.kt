package com.caa.app_comunicacion_caa

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.SystemClock
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/** Solo recoge una muestra autorizada; no sintetiza ni envía voz a una red. */
class VoiceLabCapture(private val activity: Activity) {
    companion object {
        const val PERMISSION_REQUEST = 7314
        const val EXPORT_REQUEST = 7315
    }
    private val running = AtomicBoolean(false)
    private val discard = AtomicBoolean(false)
    @Volatile private var recorder: AudioRecord? = null
    @Volatile private var failure: String? = null
    @Volatile private var startedAt = 0L
    private var pending: Pair<MethodCall, MethodChannel.Result>? = null
    private var pendingExport: Pair<File, MethodChannel.Result>? = null

    fun handle(call: MethodCall, reply: MethodChannel.Result) {
        try {
            when (call.method) {
                "start" -> {
                    require(call.argument<Boolean>("adultAuthorized") == true) { "Falta autorización expresa del padre adulto." }
                    require(call.argument<String>("termsVersion") == "1") { "Condiciones incompatibles." }
                    require(!call.argument<String>("termsText").isNullOrBlank()) { "Faltan las condiciones aceptadas." }
                    folder(call)
                    check(pending == null && pendingExport == null && !running.get() && recorder == null) { "Hay una grabación o exportación en curso." }
                    if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        pending = call to reply
                        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), PERMISSION_REQUEST)
                    } else begin(call, reply)
                }
                "stop" -> { stop(false); reply.success(null) }
                "cancel" -> {
                    pending?.second?.error("CAPTURE_CLOSED", "La captura se canceló.", null)
                    pending = null
                    stop(true)
                    reply.success(null)
                }
                "status" -> reply.success(status(call))
                "export" -> {
                    check(pending == null && pendingExport == null && !running.get() && recorder == null) { "Termina primero la grabación o exportación." }
                    val dir = folder(call)
                    check(File(dir, "reference.wav").isFile && File(dir, "consent.json").isFile) { "No hay una muestra guardada para exportar." }
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/zip"
                        putExtra(Intent.EXTRA_TITLE, "tuki-voz-prueba-${System.currentTimeMillis()}.zip")
                    }
                    pendingExport = dir to reply
                    try { activity.startActivityForResult(intent, EXPORT_REQUEST) }
                    catch (error: Exception) { pendingExport = null; throw error }
                }
                "delete" -> {
                    check(pendingExport == null && !running.get() && recorder == null) { "Termina primero la grabación o exportación." }
                    val dir = folder(call)
                    for (name in arrayOf("reference.wav", "consent.json", "reference.bak", "consent.bak", "recording.partial", "consent.partial")) {
                        val file = File(dir, name)
                        check(!file.exists() || file.delete()) { "No se pudo borrar la muestra." }
                    }
                    failure = null
                    reply.success(status(call))
                }
                else -> reply.notImplemented()
            }
        } catch (error: Exception) {
            reply.error("VOICE_SAMPLE_ERROR", error.message, null)
        }
    }

    fun permissionResult(granted: Boolean) {
        val request = pending ?: return
        pending = null
        if (!granted) request.second.error("MICROPHONE_DENIED", "No se autorizó el micrófono. Puedes seguir usando el comunicador.", null)
        else try { begin(request.first, request.second) }
        catch (error: Exception) { request.second.error("VOICE_SAMPLE_ERROR", error.message, null) }
    }

    fun exportResult(resultCode: Int, data: Intent?) {
        val request = pendingExport ?: return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pendingExport = null
            request.second.success(false)
            return
        }
        Thread({
            try {
                val wav = File(request.first, "reference.wav")
                val record = File(request.first, "consent.json")
                check(wav.length() in 44L..1500000L && record.length() in 1L..65536L) { "Formato de muestra inesperado." }
                val audio = wav.readBytes()
                val consentBytes = record.readBytes()
                val consent = JSONObject(String(consentBytes, Charsets.UTF_8))
                check(consent.optBoolean("adult_authorized") && consent.optString("owner_role") == "father"
                    && consent.optString("scope") == "local_feasibility_test"
                    && consent.optString("sample_sha256") == hash(audio)) { "La muestra no coincide con su autorización." }
                val stream = activity.contentResolver.openOutputStream(uri, "w") ?: error("No se pudo abrir el destino.")
                ZipOutputStream(stream).use { zip ->
                    for ((name, bytes) in listOf("consent.json" to consentBytes, "reference.wav" to audio)) {
                        zip.putNextEntry(ZipEntry(name))
                        zip.write(bytes)
                        zip.closeEntry()
                    }
                }
                activity.runOnUiThread {
                    if (pendingExport === request) {
                        pendingExport = null
                        request.second.success(true)
                    }
                }
            } catch (error: Exception) {
                activity.runOnUiThread {
                    if (pendingExport === request) {
                        pendingExport = null
                        request.second.error("VOICE_EXPORT_ERROR", error.message ?: "No se pudo exportar la muestra.", null)
                    }
                }
            }
        }, "TukiVoiceExport").start()
    }

    fun stop(cancel: Boolean) {
        if (cancel) discard.set(true)
        running.set(false)
        try { recorder?.stop() } catch (_: Exception) { }
    }

    fun dispose() {
        stop(true)
        pending?.second?.error("CAPTURE_CLOSED", "La grabación se cerró.", null)
        pending = null
        pendingExport?.second?.error("EXPORT_CLOSED", "La exportación se cerró. La muestra original se conserva.", null)
        pendingExport = null
    }

    private fun folder(call: MethodCall): File {
        val id = call.argument<Number>("profileId")?.toLong() ?: error("Falta el perfil.")
        require(id > 0) { "Perfil inválido." }
        val root = File(activity.filesDir, "voice_lab").canonicalFile
        val dir = File(root, id.toString()).canonicalFile
        require(dir.parentFile == root) { "Ruta inválida." }
        return dir
    }

    private fun status(call: MethodCall): Map<String, Any?> {
        val dir = folder(call)
        val wav = File(dir, "reference.wav")
        val consent = File(dir, "consent.json")
        return mapOf("recording" to running.get(), "finishing" to (!running.get() && recorder != null),
            "elapsedMs" to if (running.get()) SystemClock.elapsedRealtime() - startedAt else 0,
            "hasSample" to (wav.exists() && consent.exists()), "error" to failure,
            "path" to if (wav.exists() && consent.exists()) wav.absolutePath else null)
    }

    private fun begin(call: MethodCall, reply: MethodChannel.Result) {
        val dir = folder(call)
        check(dir.exists() || dir.mkdirs()) { "No se pudo preparar el almacenamiento privado." }
        var audio: AudioRecord? = null
        var rate = 24000
        var bufferSize = 0
        for (candidate in intArrayOf(24000, 48000)) {
            val minimum = AudioRecord.getMinBufferSize(candidate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
            if (minimum <= 0) continue
            val attempt = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, candidate,
                AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, maxOf(minimum * 2, 8192))
            if (attempt.state == AudioRecord.STATE_INITIALIZED) {
                audio = attempt; rate = candidate; bufferSize = maxOf(minimum, 4096); break
            }
            attempt.release()
        }
        val ready = audio ?: error("El dispositivo no pudo iniciar una grabación mono.")
        try { ready.startRecording() } catch (error: Exception) { ready.release(); throw error }
        if (ready.recordingState != AudioRecord.RECORDSTATE_RECORDING) {
            ready.release()
            error("El micrófono no inició.")
        }
        failure = null
        discard.set(false)
        recorder = ready
        running.set(true)
        startedAt = SystemClock.elapsedRealtime()
        val selectedRate = rate
        val selectedBuffer = bufferSize
        Thread({
            val partial = File(dir, "recording.partial")
            try {
                var bytes = 0
                RandomAccessFile(partial, "rw").use { output ->
                    output.setLength(0)
                    output.write(ByteArray(44))
                    val buffer = ByteArray(selectedBuffer)
                    val maximum = selectedRate * 2 * 15
                    while (running.get() && bytes < maximum) {
                        val count = ready.read(buffer, 0, minOf(buffer.size, maximum - bytes))
                        if (count < 0) {
                            if (running.get()) error("El micrófono interrumpió la grabación.")
                            break
                        }
                        if (count == 0) continue
                        output.write(buffer, 0, count)
                        bytes += count
                    }
                    output.seek(0)
                    waveHeader(output, bytes, selectedRate)
                    output.fd.sync()
                }
                if (!discard.get()) {
                    require(bytes >= selectedRate * 2 * 3) { "La muestra debe contener al menos 3 segundos. Intenta una frase natural de 10 a 15 segundos." }
                    val sampleHash = hash(partial.readBytes())
                    val terms = call.argument<String>("termsText")!!
                    val consent = JSONObject().put("schema_version", 1).put("adult_authorized", true)
                        .put("owner_role", "father").put("scope", "local_feasibility_test")
                        .put("terms_version", "1").put("terms_text", terms)
                        .put("terms_sha256", hash(terms.toByteArray(Charsets.UTF_8)))
                        .put("accepted_at_unix_ms", call.argument<Number>("acceptedAtMs")?.toLong() ?: System.currentTimeMillis())
                        .put("recorded_at_unix_ms", System.currentTimeMillis())
                        .put("profile_id", call.argument<Number>("profileId")!!.toLong())
                        .put("sample_sha256", sampleHash).put("sample_rate", selectedRate)
                        .put("channels", 1).put("pcm_bits", 16).put("duration_ms", bytes.toLong() * 1000 / (selectedRate * 2))
                    val consentPartial = File(dir, "consent.partial")
                    consentPartial.writeText(consent.toString(2), Charsets.UTF_8)
                    // Publicar el par con recuperación; el importador también verifica su hash.
                    val target = File(dir, "reference.wav")
                    val consentTarget = File(dir, "consent.json")
                    val previous = File(dir, "reference.bak")
                    val previousConsent = File(dir, "consent.bak")
                    check(!previous.exists() && !previousConsent.exists()) { "Hay una toma anterior pendiente de recuperar. Conserva sus archivos para revisión." }
                    val hadSample = target.exists()
                    val hadConsent = consentTarget.exists()
                    try {
                        if (hadSample) check(target.renameTo(previous)) { "No se pudo preservar la muestra anterior." }
                        if (hadConsent) check(consentTarget.renameTo(previousConsent)) { "No se pudo preservar la autorización anterior." }
                        check(partial.renameTo(target)) { "No se pudo guardar la muestra." }
                        check(consentPartial.renameTo(consentTarget)) { "No se pudo guardar la autorización." }
                    } catch (error: Exception) {
                        if (previous.exists()) { target.delete(); previous.renameTo(target) }
                        else if (!hadSample) target.delete()
                        if (previousConsent.exists()) { consentTarget.delete(); previousConsent.renameTo(consentTarget) }
                        else if (!hadConsent) consentTarget.delete()
                        throw error
                    }
                    previous.delete()
                    previousConsent.delete()
                }
            } catch (error: Exception) { failure = error.message ?: "No se pudo guardar la muestra." }
            finally {
                running.set(false)
                try { ready.stop() } catch (_: Exception) { }
                ready.release()
                if (partial.exists()) partial.delete()
                File(dir, "consent.partial").delete()
                // Mantener ocupado el capturador hasta terminar de limpiar los archivos.
                recorder = null
            }
        }, "TukiVoiceSample").start()
        reply.success(mapOf("recording" to true, "sampleRate" to rate))
    }

    private fun hash(bytes: ByteArray): String = MessageDigest.getInstance("SHA-256")
        .digest(bytes).joinToString("") { "%02x".format(it.toInt() and 255) }

    private fun waveHeader(out: RandomAccessFile, size: Int, rate: Int) {
        fun intLE(value: Int) { out.write(byteArrayOf(value.toByte(), (value shr 8).toByte(), (value shr 16).toByte(), (value shr 24).toByte())) }
        fun shortLE(value: Int) { out.write(byteArrayOf(value.toByte(), (value shr 8).toByte())) }
        out.writeBytes("RIFF"); intLE(size + 36); out.writeBytes("WAVEfmt "); intLE(16)
        shortLE(1); shortLE(1); intLE(rate); intLE(rate * 2); shortLE(2); shortLE(16)
        out.writeBytes("data"); intLE(size)
    }
}
