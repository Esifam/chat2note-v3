package com.esifam.chat2notes

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.RemoteInput
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.GeneratedPluginRegistrant
import org.json.JSONArray
import org.json.JSONObject

class KeepAliveService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var backgroundEngine: FlutterEngine? = null
    private var backgroundChannel: MethodChannel? = null

    // Mirrors the Dart background runner's _running flag so the foreground
    // Activity can ask whether an in-flight job may still complete (prevents
    // loadMessages from mis-marking `sending` messages as interrupted).
    @Volatile
    private var bgRunning = false

    override fun onCreate() {
        super.onCreate()
        activeInstance = this
        ensureChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        if (action == ACTION_NOTIFICATION_SEND) {
            val reply = RemoteInput.getResultsFromIntent(intent)
                ?.getCharSequence(KEY_TEXT_REPLY)
                ?.toString()
                ?.trim()
            if (!reply.isNullOrEmpty()) {
                enqueuePendingJob("{\"text\":" + JSONObject.quote(reply) + "}")
                setBackgroundWorkResourcesHeld(true)
                startForeground(NOTIFICATION_ID, buildNotification(working = true))
                startBackgroundSendEngine()
            }
            return START_REDELIVER_INTENT
        }

        if (action == ACTION_ENQUEUE_SEND) {
            setBackgroundWorkResourcesHeld(true)
            startForeground(NOTIFICATION_ID, buildNotification(working = true))
            startBackgroundSendEngine()
            return START_REDELIVER_INTENT
        }

        val working = (intent?.getBooleanExtra(EXTRA_WORKING, false) ?: false) || hasPendingJobs()
        setBackgroundWorkResourcesHeld(working)
        startForeground(NOTIFICATION_ID, buildNotification(working))
        if (working && hasPendingJobs()) startBackgroundSendEngine()
        return START_REDELIVER_INTENT
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        if (activeInstance === this) activeInstance = null
        setBackgroundWorkResourcesHeld(false)
        backgroundChannel?.setMethodCallHandler(null)
        backgroundChannel = null
        backgroundEngine?.destroy()
        backgroundEngine = null
        super.onDestroy()
    }

    private fun setBackgroundWorkResourcesHeld(held: Boolean) {
        if (held) {
            if (wakeLock?.isHeld != true) {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = pm.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "Chat2note:BackgroundSave",
                ).apply {
                    setReferenceCounted(false)
                    acquire(30 * 60 * 1000L)
                }
            }
            if (wifiLock?.isHeld != true) {
                val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                wifiLock = wifiManager.createWifiLock(mode, "Chat2note:BackgroundNetwork").apply {
                    setReferenceCounted(false)
                    acquire()
                }
            }
        } else {
            wakeLock?.let {
                if (it.isHeld) it.release()
            }
            wakeLock = null
            wifiLock?.let {
                if (it.isHeld) it.release()
            }
            wifiLock = null
        }
    }

    private fun buildNotification(working: Boolean = false): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val sendIntent = Intent(this, KeepAliveService::class.java).apply {
            action = ACTION_NOTIFICATION_SEND
            type = "text/plain"
        }
        val sendPendingIntent = PendingIntent.getService(
            this,
            1,
            sendIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
        )
        val remoteInput = RemoteInput.Builder(KEY_TEXT_REPLY)
            .setLabel("发送到默认笔记")
            .build()
        val sendAction = NotificationCompat.Action.Builder(
            android.R.drawable.ic_menu_send,
            "点击输入",
            sendPendingIntent,
        )
            .addRemoteInput(remoteInput)
            .setShowsUserInterface(false)
            .build()

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("Chat2note 正在运行")
            .setContentText(if (working) "正在生成并保存笔记" else "可在通知栏输入文本发送到默认笔记")
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPendingIntent)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .addAction(sendAction)
            .build()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Chat2note 保活",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Chat2note 前台服务"
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun startBackgroundSendEngine() {
        mainHandler.post {
            val existing = backgroundEngine
            val channel = backgroundChannel
            if (existing != null && channel != null) {
                channel.invokeMethod("ping", null, object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        channel.invokeMethod("processQueue", null)
                    }

                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        rebuildEngine()
                    }

                    override fun notImplemented() {
                        rebuildEngine()
                    }
                })
                return@post
            }
            rebuildEngine()
        }
    }

    private fun rebuildEngine() {
        mainHandler.post {
            backgroundChannel?.setMethodCallHandler(null)
            backgroundChannel = null
            backgroundEngine?.destroy()
            backgroundEngine = null

            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(applicationContext)
            loader.ensureInitializationComplete(applicationContext, null)

            val engine = FlutterEngine(applicationContext)
            GeneratedPluginRegistrant.registerWith(engine)
            val channel = MethodChannel(
                engine.dartExecutor.binaryMessenger,
                BACKGROUND_CHANNEL,
            )
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "takePendingSendJobs" -> {
                        result.success(takePendingJobs())
                    }
                    "backgroundSendDone" -> {
                        result.success(null)
                        onBackgroundSendDone()
                    }
                    "setBgRunning" -> {
                        bgRunning = (call.arguments as? Boolean) ?: false
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
            backgroundEngine = engine
            backgroundChannel = channel

            val entrypoint = DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "backgroundSendMain",
            )
            engine.dartExecutor.executeDartEntrypoint(entrypoint)
        }
    }

    private fun onBackgroundSendDone() {
        mainHandler.post {
            bgRunning = false
            if (hasPendingJobs()) {
                setBackgroundWorkResourcesHeld(true)
                startForeground(NOTIFICATION_ID, buildNotification(working = true))
                backgroundChannel?.invokeMethod("processQueue", null)
            } else {
                setBackgroundWorkResourcesHeld(false)
                startForeground(NOTIFICATION_ID, buildNotification(working = false))
            }
        }
    }

    /// Enqueues a job JSON string (legacy text entries still accepted).
    fun enqueuePendingJob(jobJson: String) {
        writePendingJob(applicationContext, jobJson)
    }

    private fun takePendingJobs(): List<String> {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_PENDING_JOBS, "[]") ?: "[]"
        prefs.edit().putString(PREFS_PENDING_JOBS, "[]").apply()
        val array = JSONArray(raw)
        val out = mutableListOf<String>()
        for (i in 0 until array.length()) {
            val entry = array.optString(i).trim()
            if (entry.isNotEmpty()) out.add(entry)
        }
        bgRunning = true
        return out
    }

    private fun hasPendingJobs(): Boolean {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = JSONArray(prefs.getString(PREFS_PENDING_JOBS, "[]") ?: "[]")
        return array.length() > 0
    }

    fun isBackgroundWorking(): Boolean = bgRunning || hasPendingJobs()

    /// Static helpers used by [MainActivity] (and other components) to enqueue
    /// a job and kick off the background engine without instantiating a
    /// component instance manually.
    companion object {
        const val CHANNEL_ID = "chat2note_keep_alive"
        const val NOTIFICATION_ID = 1001
        const val ACTION_NOTIFICATION_SEND = "com.esifam.chat2notes.NOTIFICATION_SEND"
        const val ACTION_ENQUEUE_SEND = "com.esifam.chat2notes.ENQUEUE_SEND"
        const val KEY_TEXT_REPLY = "chat2note_text_reply"
        const val EXTRA_WORKING = "chat2note_working"
        const val EXTRA_JOB_JSON = "chat2note_job_json"
        private const val BACKGROUND_CHANNEL = "com.esifam.chat2notes/background"
        private const val PREFS_NAME = "chat2note_background_send"
        private const val PREFS_PENDING_JOBS = "pending_jobs"
        @Volatile
        private var activeInstance: KeepAliveService? = null

        fun writePendingJob(context: Context, jobJson: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val array = JSONArray(prefs.getString(PREFS_PENDING_JOBS, "[]") ?: "[]")
            array.put(jobJson)
            prefs.edit().putString(PREFS_PENDING_JOBS, array.toString()).apply()
        }

        fun isBackgroundWorking(context: Context): Boolean {
            if (activeInstance?.isBackgroundWorking() == true) return true
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val array = JSONArray(prefs.getString(PREFS_PENDING_JOBS, "[]") ?: "[]")
            return array.length() > 0
        }
    }
}
