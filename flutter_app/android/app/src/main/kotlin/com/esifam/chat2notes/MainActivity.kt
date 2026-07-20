package com.esifam.chat2notes

import android.Manifest
import android.content.ClipboardManager
import android.content.ClipDescription
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.provider.Settings
import android.util.Base64
import androidx.core.app.ActivityCompat
import androidx.core.app.RemoteInput
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.esifam.chat2notes/native"
    private var methodChannel: MethodChannel? = null
    private var backgroundExecutionRequestShown = false

    private val NOTIFICATION_PERMISSION_REQUEST = 1201

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel
        channel.setMethodCallHandler { call, result ->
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
                    "startKeepAliveService" -> {
                        val working = (call.arguments as? Map<*, *>)?.get("working") as? Boolean ?: false
                        if (working) requestBackgroundExecutionExemption()
                        startKeepAliveService(working)
                        result.success(null)
                    }
                    "stopKeepAliveService" -> {
                        stopService(Intent(this, KeepAliveService::class.java))
                        result.success(null)
                    }
                    "enqueueSendJob" -> {
                        val jobJson = call.arguments as? String
                        if (jobJson == null) {
                            result.error("bad_args", "job json missing", null)
                        } else {
                            requestBackgroundExecutionExemption()
                            // Enqueue in KeepAliveService's shared prefs, then
                            // start the service (which kicks off the background
                            // Dart engine) so completion + file save happens off
                            // the main Activity isolate. This is the main path
                            // used by the UI to offload completion + file save
                            // so it survives Activity destruction.
                            KeepAliveService.writePendingJob(this, jobJson)
                            val service = Intent(this, KeepAliveService::class.java).apply {
                                action = KeepAliveService.ACTION_ENQUEUE_SEND
                                putExtra(KeepAliveService.EXTRA_WORKING, true)
                            }
                            ContextCompat.startForegroundService(this, service)
                            result.success(null)
                        }
                    }
                    "isBackgroundWorking" -> {
                        result.success(KeepAliveService.isBackgroundWorking(this))
                    }
                    "getLaunchIntent" -> {
                        result.success(buildLaunchIntentMap())
                    }
                    "getClipboardImage" -> {
                        result.success(readClipboardImage())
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

    private fun readClipboardImage(): Map<String, Any>? {
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val clip = clipboard.primaryClip ?: return null
        val desc = clipboard.primaryClipDescription ?: return null
        if (!desc.hasMimeType(ClipDescription.MIMETYPE_TEXT_URILIST) &&
            !desc.hasMimeType("image/*")
        ) {
            return null
        }
        for (i in 0 until clip.itemCount) {
            val uri = clip.getItemAt(i).uri ?: continue
            val mime = contentResolver.getType(uri) ?: "image/png"
            if (!mime.startsWith("image/")) continue
            return readImage(mime, uri)
        }
        return null
    }

    // singleTask: when the app is already running, a new share/process-text
    // intent arrives via onNewIntent. Capture it so getActivity().getIntent()
    // returns the most recent one when getLaunchIntent is called.
    override fun onNewIntent(intent: Intent) {
        setIntent(intent)
        super.onNewIntent(intent)
        methodChannel?.invokeMethod("intentChanged", null)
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

    private fun startKeepAliveService(working: Boolean = false) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                NOTIFICATION_PERMISSION_REQUEST,
            )
        }
        val intent = Intent(this, KeepAliveService::class.java).apply {
            putExtra(KeepAliveService.EXTRA_WORKING, working)
        }
        ContextCompat.startForegroundService(this, intent)
    }

    private fun requestBackgroundExecutionExemption() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || backgroundExecutionRequestShown) return
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (powerManager.isIgnoringBatteryOptimizations(packageName)) return
        backgroundExecutionRequestShown = true
        try {
            startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            })
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIFICATION_PERMISSION_REQUEST) {
            val intent = Intent(this, KeepAliveService::class.java)
            ContextCompat.startForegroundService(this, intent)
        }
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
            if (KeepAliveService.ACTION_NOTIFICATION_SEND == action) {
                val reply = RemoteInput.getResultsFromIntent(intent)
                    ?.getCharSequence(KeepAliveService.KEY_TEXT_REPLY)
                    ?.toString()
                    ?.trim()
                if (!reply.isNullOrEmpty()) {
                    result["text"] = reply
                    result["source"] = "notification"
                    startKeepAliveService(true)
                }
            } else if (Intent.ACTION_SEND == action) {
                val type = intent.type
                val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                if (text != null) result["text"] = text
                val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                }
                if (uri != null) {
                    val streamMime = contentResolver.getType(uri) ?: type
                    if (streamMime?.startsWith("image/") == true ||
                        type?.startsWith("image/") == true ||
                        type == "*/*"
                    ) {
                        val image = readImage(streamMime ?: type, uri)
                        if (image != null) result["image"] = image
                    }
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
    private fun readImage(rawMime: String?, uri: Uri): Map<String, Any>? {
        var mime = contentResolver.getType(uri) ?: rawMime
        val input = contentResolver.openInputStream(uri)
            ?: throw RuntimeException("Unable to open input stream for URI: $uri")
        try {
            val buffer = ByteArrayOutputStream()
            val chunk = ByteArray(8192)
            var n = input.read(chunk)
            while (n != -1) {
                buffer.write(chunk, 0, n)
                n = input.read(chunk)
            }
            val bytes = buffer.toByteArray()
            mime = normalizeImageMime(mime, bytes)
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
            input.close()
        }
    }

    private fun normalizeImageMime(rawMime: String?, bytes: ByteArray): String {
        val mime = rawMime?.lowercase()?.trim()
        if (!mime.isNullOrEmpty() && mime != "image/*" && mime.startsWith("image/")) {
            return if (mime == "image/jpg") "image/jpeg" else mime
        }
        if (bytes.size >= 12) {
            if (bytes[0] == 0xFF.toByte() && bytes[1] == 0xD8.toByte() && bytes[2] == 0xFF.toByte()) {
                return "image/jpeg"
            }
            if (bytes[0] == 0x89.toByte() && bytes[1] == 0x50.toByte() &&
                bytes[2] == 0x4E.toByte() && bytes[3] == 0x47.toByte()) {
                return "image/png"
            }
            if (bytes[0] == 0x47.toByte() && bytes[1] == 0x49.toByte() && bytes[2] == 0x46.toByte()) {
                return "image/gif"
            }
            if (bytes[0] == 0x52.toByte() && bytes[1] == 0x49.toByte() &&
                bytes[2] == 0x46.toByte() && bytes[3] == 0x46.toByte() &&
                bytes[8] == 0x57.toByte() && bytes[9] == 0x45.toByte() &&
                bytes[10] == 0x42.toByte() && bytes[11] == 0x50.toByte()) {
                return "image/webp"
            }
        }
        return "image/png"
    }
}
