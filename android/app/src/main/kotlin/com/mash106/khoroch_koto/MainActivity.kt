package com.mash106.khoroch_koto

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException

/**
 * Opens Android's own "save file" and "open file" screens for backups.
 * The user picks the place, so the app needs no storage permission.
 */
class MainActivity : FlutterActivity() {
    private var waiting: MethodChannel.Result? = null
    private var textToSave = ""

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khoroch_koto/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "save" -> {
                        textToSave = call.argument<String>("text") ?: ""
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                        intent.addCategory(Intent.CATEGORY_OPENABLE)
                        intent.type = "application/json"
                        intent.putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                        show(intent, SAVE, result)
                    }
                    "open" -> {
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                        intent.addCategory(Intent.CATEGORY_OPENABLE)
                        intent.type = "*/*"
                        show(intent, OPEN, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun show(intent: Intent, code: Int, result: MethodChannel.Result) {
        if (waiting != null) {
            result.error("busy", "A file screen is already open", null)
            return
        }
        waiting = result
        try {
            startActivityForResult(intent, code)
        } catch (e: ActivityNotFoundException) {
            waiting = null
            result.error("no_app", "This phone has no file picker", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE && requestCode != OPEN) return
        val result = waiting ?: return
        waiting = null

        // No file means the user pressed back.
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        try {
            if (requestCode == SAVE) {
                if (uri != null) write(uri)
                result.success(uri != null)
            } else {
                result.success(if (uri != null) read(uri) else null)
            }
        } catch (e: Exception) {
            result.error("file", e.message, null)
        }
    }

    private fun write(uri: Uri) {
        val output = contentResolver.openOutputStream(uri, "wt")
            ?: throw IOException("Could not open the file")
        output.use { it.write(textToSave.toByteArray(Charsets.UTF_8)) }
    }

    private fun read(uri: Uri): String {
        val input = contentResolver.openInputStream(uri)
            ?: throw IOException("Could not open the file")
        val bytes = ByteArrayOutputStream()
        input.use {
            val buffer = ByteArray(8192)
            while (true) {
                val count = it.read(buffer)
                if (count < 0) break
                bytes.write(buffer, 0, count)
                // A real backup is far smaller. This stops a video by mistake.
                if (bytes.size() > 20_000_000) throw IOException("File is too big")
            }
        }
        return String(bytes.toByteArray(), Charsets.UTF_8)
    }

    companion object {
        private const val SAVE = 4101
        private const val OPEN = 4102
    }
}
