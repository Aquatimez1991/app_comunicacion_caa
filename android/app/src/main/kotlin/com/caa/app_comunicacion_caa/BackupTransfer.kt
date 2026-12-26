package com.caa.app_comunicacion_caa

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Copia un archivo entre la caché privada y el documento que elige el adulto. */
class BackupTransfer(private val activity: Activity) {
    companion object {
        const val EXPORT_REQUEST = 7316
        const val IMPORT_REQUEST = 7317
    }
    private class Request(val reply: MethodChannel.Result, val source: File?, val maxBytes: Long)
    private var pending: Request? = null

    fun handle(call: MethodCall, reply: MethodChannel.Result) {
        try {
            check(pending == null) { "Hay otra copia en curso." }
            when (call.method) {
                "export" -> {
                    val source = File(call.argument<String>("path")!!).canonicalFile
                    require(source.parentFile == activity.cacheDir.canonicalFile && source.isFile) { "Ruta inválida." }
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/zip"
                        putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")!!)
                    }
                    launch(intent, EXPORT_REQUEST, Request(reply, source, 0))
                }
                "import" -> {
                    // Algunos proveedores no etiquetan los ZIP; el contenido se valida después.
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(
                            "application/zip", "application/x-zip-compressed", "application/octet-stream"))
                    }
                    launch(intent, IMPORT_REQUEST, Request(reply, null, call.argument<Number>("maxBytes")!!.toLong()))
                }
                else -> reply.notImplemented()
            }
        } catch (error: Exception) {
            reply.error("BACKUP_ERROR", error.message, null)
        }
    }

    private fun launch(intent: Intent, code: Int, request: Request) {
        pending = request
        try { activity.startActivityForResult(intent, code) }
        catch (error: Exception) { pending = null; throw error }
    }

    fun result(requestCode: Int, resultCode: Int, data: Intent?) {
        val request = pending ?: return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending = null
            request.reply.success(if (requestCode == EXPORT_REQUEST) false else null)
            return
        }
        Thread({
            try {
                val value: Any = if (requestCode == EXPORT_REQUEST) write(request.source!!, uri)
                    else read(uri, request.maxBytes)
                finish(request) { it.success(value) }
            } catch (error: Exception) {
                finish(request) { it.error("BACKUP_ERROR", error.message, null) }
            }
        }, "TukiBackup").start()
    }

    fun dispose() {
        pending?.reply?.error("BACKUP_CLOSED", "La copia se interrumpió.", null)
        pending = null
    }

    private fun finish(request: Request, answer: (MethodChannel.Result) -> Unit) = activity.runOnUiThread {
        if (pending === request) {
            pending = null
            answer(request.reply)
        }
    }

    private fun write(source: File, uri: Uri): Boolean {
        val stream = activity.contentResolver.openOutputStream(uri, "wt") ?: error("No se pudo abrir el destino.")
        try {
            stream.use { output -> source.inputStream().use { it.copyTo(output) } }
        } catch (error: Exception) {
            // No dejar un archivo incompleto que parezca una copia válida.
            try { DocumentsContract.deleteDocument(activity.contentResolver, uri) } catch (_: Exception) { }
            throw error
        }
        return true
    }

    private fun read(uri: Uri, maxBytes: Long): String {
        val target = File(activity.cacheDir, "tuki_backup_import.zip")
        try {
            val stream = activity.contentResolver.openInputStream(uri) ?: error("No se pudo abrir el archivo.")
            stream.use { input ->
                target.outputStream().use { output ->
                    val buffer = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        total += count
                        check(total <= maxBytes) { "El archivo es demasiado grande." }
                        output.write(buffer, 0, count)
                    }
                }
            }
        } catch (error: Exception) {
            target.delete()
            throw error
        }
        return target.absolutePath
    }
}
