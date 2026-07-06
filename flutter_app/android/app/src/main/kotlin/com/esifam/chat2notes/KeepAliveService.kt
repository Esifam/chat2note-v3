package com.esifam.chat2notes

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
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

class KeepAliveService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var backgroundEngine: FlutterEngine? = null
    private var backgroundChannel: MethodChannel? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_NOTIFICATION_SEND) {
            val reply = RemoteInput.getResultsFromIntent(intent)
                ?.getCharSequence(KEY_TEXT_REPLY)
                ?.toString()
                ?.trim()
            if (!reply.isNullOrEmpty()) {
                enqueuePendingText(reply)
                setWakeLockHeld(true)
                startForeground(NOTIFICATION_ID, buildNotification(working = true))
                startBackgroundSendEngine()
            }
            return START_STICKY
        }

        val working = intent?.getBooleanExtra(EXTRA_WORKING, false) ?: false
        setWakeLockHeld(working)
        startForeground(NOTIFICATION_ID, buildNotification(working))
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        setWakeLockHeld(false)
        backgroundChannel?.setMethodCallHandler(null)
        backgroundChannel = null
        backgroundEngine?.destroy()
        backgroundEngine = null
        super.onDestroy()
    }

    private fun setWakeLockHeld(held: Boolean) {
        if (held) {
            if (wakeLock?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "Chat2note:BackgroundSave",
            ).apply {
                setReferenceCounted(false)
                acquire(30 * 60 * 1000L)
            }
        } else {
            wakeLock?.let {
                if (it.isHeld) it.release()
            }
            wakeLock = null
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
            if (existing != null) {
                backgroundChannel?.invokeMethod("processQueue", null)
                return@post
            }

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
                    "takePendingNotificationTexts" -> {
                        result.success(takePendingTexts())
                    }
                    "backgroundSendDone" -> {
                        result.success(null)
                        onBackgroundSendDone()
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
            if (hasPendingTexts()) {
                setWakeLockHeld(true)
                startForeground(NOTIFICATION_ID, buildNotification(working = true))
                backgroundChannel?.invokeMethod("processQueue", null)
            } else {
                setWakeLockHeld(false)
                startForeground(NOTIFICATION_ID, buildNotification(working = false))
            }
        }
    }

    private fun enqueuePendingText(text: String) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = JSONArray(prefs.getString(PREFS_PENDING_TEXTS, "[]") ?: "[]")
        array.put(text)
        prefs.edit().putString(PREFS_PENDING_TEXTS, array.toString()).apply()
    }

    private fun takePendingTexts(): List<String> {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = JSONArray(prefs.getString(PREFS_PENDING_TEXTS, "[]") ?: "[]")
        prefs.edit().putString(PREFS_PENDING_TEXTS, "[]").apply()
        val out = mutableListOf<String>()
        for (i in 0 until array.length()) {
            val text = array.optString(i).trim()
            if (text.isNotEmpty()) out.add(text)
        }
        return out
    }

    private fun hasPendingTexts(): Boolean {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = JSONArray(prefs.getString(PREFS_PENDING_TEXTS, "[]") ?: "[]")
        return array.length() > 0
    }

    companion object {
        const val CHANNEL_ID = "chat2note_keep_alive"
        const val NOTIFICATION_ID = 1001
        const val ACTION_NOTIFICATION_SEND = "com.esifam.chat2notes.NOTIFICATION_SEND"
        const val KEY_TEXT_REPLY = "chat2note_text_reply"
        const val EXTRA_WORKING = "chat2note_working"
        private const val BACKGROUND_CHANNEL = "com.esifam.chat2notes/background"
        private const val PREFS_NAME = "chat2note_background_send"
        private const val PREFS_PENDING_TEXTS = "pending_texts"
    }
}
