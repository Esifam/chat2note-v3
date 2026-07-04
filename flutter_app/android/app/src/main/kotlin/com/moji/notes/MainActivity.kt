package com.moji.notes

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.moji.notes/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAllFilesAccessGranted" -> {
                        result.success(isAllFilesAccessGranted())
                    }
                    "openAllFilesAccessSettings" -> {
                        openAllFilesAccessSettings()
                        result.success(null)
                    }
                    "getExternalStoragePath" -> {
                        result.success(getExternalStoragePath())
                    }
                    "getLaunchIntent" -> {
                        result.success(buildLaunchIntentMap())
                    }
                    "clearLaunchIntent" -> {
                        // Mark the current share/process intent as consumed by
                        // replacing it with an empty MAIN intent so subsequent
                        // getLaunchIntent calls won't repeatedly return the same payload.
                        setIntent(Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_LAUNCHER)
                        })
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // singleTask: when the app is already running, a new share/process-text
    // intent arrives via onNewIntent. Capture it so getActivity().getIntent()
    // returns the most recent one when getLaunchIntent is called.
    override fun onNewIntent(intent: Intent) {
        setIntent(intent)
        super.onNewIntent(intent)
    }

    private fun isAllFilesAccessGranted(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Environment.isExternalStorageManager()
        } else {
            true
        }
    }

    private fun openAllFilesAccessSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val intent = Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION)
                intent.data = Uri.parse("package:$packageName")
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
            } catch (e: Exception) {
                val intent = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
            }
        }
    }

    private fun getExternalStoragePath(): String? {
        return Environment.getExternalStorageDirectory()?.absolutePath
    }

    /**
     * Builds a map describing the launch / share intent:
     *   {
     *     text: String?,
     *     image: { dataUrl: String, filename: String, mimeType: String }?,
     *     error: String?  (only present when something went wrong)
     *   }
     *
     * Mirrors the original Capacitor AppIntentPlugin behavior.
     */
    @Suppress("deprecation")
    private fun buildLaunchIntentMap(): Map<String, Any?> {
        val result = mutableMapOf<String, Any?>("text" to null, "image" to null)
        try {
            val intent: Intent? = intent
            if (intent == null) return result
            val action = intent.action
            if (Intent.ACTION_SEND == action) {
                val type = intent.type
                if (type != null && type.startsWith("image/")) {
                    val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                    if (text != null) result["text"] = text
                    val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                    } else {
                        intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                    }
                    if (uri != null) {
                        val image = readImage(intent, uri)
                        if (image != null) result["image"] = image
                    }
                } else {
                    val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                    if (text != null) result["text"] = text
                }
            } else if (Intent.ACTION_PROCESS_TEXT == action) {
                val seq = intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)
                if (seq != null) result["text"] = seq.toString()
            }
        } catch (e: Exception) {
            result["error"] = e.message ?: e.javaClass.simpleName
        }
        return result
    }

    @Throws(Exception::class)
    private fun readImage(intent: Intent, uri: Uri): Map<String, Any>? {
        var mime = intent.type
        if (mime.isNullOrEmpty()) mime = "image/png"
        val is_: InputStream? = contentResolver.openInputStream(uri)
            ?: throw RuntimeException("Unable to open input stream for URI: $uri")
        try {
            val buffer = ByteArrayOutputStream()
            val chunk = ByteArray(8192)
            var n = is_.read(chunk)
            while (n != -1) {
                buffer.write(chunk, 0, n)
                n = is_.read(chunk)
            }
            val bytes = buffer.toByteArray()
            val base64 = Base64.encodeToString(bytes, Base64.NO_WRAP)
            val ext: String = when (mime) {
                "image/jpeg", "image/jpg" -> ".jpg"
                "image/webp" -> ".webp"
                "image/gif" -> ".gif"
                "image/png" -> ".png"
                else -> ".png"
            }
            val filename = "shared-" + System.currentTimeMillis() + ext
            val dataUrl = "data:$mime;base64,$base64"
            return mapOf(
                "dataUrl" to dataUrl,
                "filename" to filename,
                "mimeType" to mime,
            )
        } finally {
            is_.close()
        }
    }
}