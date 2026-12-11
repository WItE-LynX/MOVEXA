package com.lynxd.movexa

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Keeps the app process (and therefore the Flutter isolate that owns the HTTP
 * sockets) alive while episodes download in the background.
 *
 * The actual downloads stay in Dart. This service only provides the Android
 * lifecycle guarantee: an ongoing `dataSync` foreground notification plus a
 * partial wake lock, so a backgrounded MOVEXA is not frozen or reclaimed.
 */
class DownloadForegroundService : Service() {
    companion object {
        private const val CHANNEL_ID = "movexa_downloads"
        private const val CHANNEL_NAME = "Downloads"
        private const val NOTIFICATION_ID = 4107
        private const val ACTION_UPDATE = "com.lynxd.movexa.downloads.UPDATE"
        private const val ACTION_STOP = "com.lynxd.movexa.downloads.STOP"
        private const val EXTRA_TEXT = "text"
        private const val WAKE_TAG = "MOVEXA:downloads"
        private const val WAKE_TIMEOUT_MS = 6 * 60 * 60 * 1000L

        fun start(context: Context, text: String) {
            val intent = Intent(context, DownloadForegroundService::class.java).apply {
                action = ACTION_UPDATE
                putExtra(EXTRA_TEXT, text)
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            context.stopService(
                Intent(context, DownloadForegroundService::class.java),
            )
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Keeps episode downloads running in the background"
                setShowBadge(false)
            }
            manager?.createNotificationChannel(channel)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }
        val text = intent
            ?.getStringExtra(EXTRA_TEXT)
            ?.takeIf { it.isNotBlank() }
            ?: "Downloading in the background"
        val notification = buildNotification(text)
        // Safe to repeat: the same notification id updates the ongoing card,
        // and Android still expects a foreground promotion for every start
        // request delivered to the service.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        acquireWakeLock()
        return START_NOT_STICKY
    }

    /** Android 15 caps dataSync foreground services; stop cleanly at the cap. */
    override fun onTimeout(startId: Int, fgsType: Int) {
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun buildNotification(text: String): Notification {
        val launch = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            this,
            0,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle("MOVEXA downloads")
            .setContentText(text)
            .setContentIntent(pending)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setProgress(0, 0, true)
            .build()
    }

    private fun acquireWakeLock() {
        try {
            if (wakeLock == null) {
                val power = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = power.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    WAKE_TAG,
                ).apply { setReferenceCounted(false) }
            }
            val lock = wakeLock
            if (lock != null && !lock.isHeld) {
                lock.acquire(WAKE_TIMEOUT_MS)
            }
        } catch (_: Exception) {
            // The service still keeps the process foreground without it.
        }
    }

    private fun releaseWakeLock() {
        try {
            wakeLock?.takeIf { it.isHeld }?.release()
        } catch (_: Exception) {
            // Nothing else to do.
        }
        wakeLock = null
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Removing the app from recents destroys its Flutter engine, so a
        // lingering download notification would be false.
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        releaseWakeLock()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
