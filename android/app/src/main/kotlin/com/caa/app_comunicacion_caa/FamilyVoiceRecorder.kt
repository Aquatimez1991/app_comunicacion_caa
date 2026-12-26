package com.caa.app_comunicacion_caa

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import android.os.SystemClock
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Graba una palabra o frase breve de un familiar en la caché privada. */
class FamilyVoiceRecorder(private val activity: Activity) {
    companion object {
        const val PERMISSION_REQUEST = 7318
        private const val MIN_MS = 300L
        /** La pantalla corta antes; este tope solo cubre un fallo de la interfaz. */
        private const val MAX_MS = 15_000
    }
    private var recorder: MediaRecorder? = null
    private var startedAt = 0L
    private var pending: MethodChannel.Result? = null
    private val folder get() = File(activity.cacheDir, "family_voice")
    private val take get() = File(folder, "take.m4a")

    fun handle(call: MethodCall, reply: MethodChannel.Result) {
        try {
            when (call.method) {
                "start" -> {
                    check(pending == null && recorder == null) { "Hay una grabación en curso." }
                    if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        pending = reply
                        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), PERMISSION_REQUEST)
                    } else begin(reply)
                }
                "stop" -> reply.success(finish())
                "cancel" -> { dispose(); reply.success(null) }
                else -> reply.notImplemented()
            }
        } catch (error: Exception) {
            reply.error("FAMILY_VOICE_ERROR", error.message, null)
        }
    }

    fun permissionResult(granted: Boolean) {
        val reply = pending ?: return
        pending = null
        if (!granted) reply.error("MICROPHONE_DENIED",
            "No se autorizó el micrófono. Puedes permitirlo en los ajustes de Android.", null)
        else try { begin(reply) }
        catch (error: Exception) { reply.error("FAMILY_VOICE_ERROR", error.message, null) }
    }

    /** Al salir de la app no se sigue grabando; una toma ya terminada se conserva. */
    fun interrupt() {
        val active = recorder ?: return
        recorder = null
        try { active.stop() } catch (_: RuntimeException) { }
        active.release()
        take.delete()
    }

    fun dispose() {
        interrupt()
        take.delete()
        pending?.error("CAPTURE_CLOSED", "La grabación se cerró.", null)
        pending = null
    }

    private fun begin(reply: MethodChannel.Result) {
        check(folder.isDirectory || folder.mkdirs()) { "No se pudo preparar el almacenamiento privado." }
        val next = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(activity)
            else @Suppress("DEPRECATION") MediaRecorder()
        try {
            next.setAudioSource(MediaRecorder.AudioSource.MIC)
            next.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            next.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            next.setAudioChannels(1)
            next.setAudioSamplingRate(44_100)
            next.setAudioEncodingBitRate(96_000)
            next.setMaxDuration(MAX_MS)
            next.setOutputFile(take.absolutePath)
            next.prepare()
            next.start()
        } catch (error: Exception) {
            next.release()
            take.delete()
            throw IllegalStateException("No se pudo usar el micrófono. Cierra otras aplicaciones que lo usen y reinténtalo.", error)
        }
        recorder = next
        startedAt = SystemClock.elapsedRealtime()
        reply.success(null)
    }

    private fun finish(): String {
        val active = recorder ?: error("La grabación se interrumpió. Vuelve a intentarlo.")
        recorder = null
        val elapsed = SystemClock.elapsedRealtime() - startedAt
        // MediaRecorder falla al detenerse si no llegó a recibir audio.
        val valid = try { active.stop(); elapsed >= MIN_MS } catch (_: RuntimeException) { false }
        active.release()
        if (!valid) {
            take.delete()
            error("La grabación quedó demasiado corta. Vuelve a intentarlo.")
        }
        return take.absolutePath
    }
}
