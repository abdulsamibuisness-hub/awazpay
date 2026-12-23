package com.awazpay.awazpay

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
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Keeps the AwazPay process alive and TextToSpeech initialized even when the
 * user swipes the app away or locks the phone screen, ensuring instant spoken
 * payment announcements.
 */
class AwazForegroundService : Service() {

    override fun onCreate() {
        super.onCreate()
        createChannel()
        startForegroundCompat(buildNotification("Soundbox ON • Payments sun raha hai"))
        AwazDiagnostics.foregroundRunning = true
        AwazDiagnostics.log(applicationContext, "Foreground service started")
        UrduVoiceSpeaker.ensureInitialized(applicationContext)
    }

    override fun onDestroy() {
        AwazDiagnostics.foregroundRunning = false
        super.onDestroy()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action

        if (action == ACTION_STOP) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val settings = AwazPayPrefs.getSettings(applicationContext)
        if (!settings.masterEnabled && action != ACTION_SPEAK) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        startForegroundCompat(buildNotification("Soundbox ON • Payments sun raha hai"))
        UrduVoiceSpeaker.ensureInitialized(applicationContext)

        if (action == ACTION_SPEAK) {
            val text = intent.getStringExtra(EXTRA_URDU_TEXT) ?: ""
            val roman = intent.getStringExtra(EXTRA_ROMAN_FALLBACK)
            val force = intent.getBooleanExtra(EXTRA_FORCE, false)
            if (text.isNotBlank()) {
                startForegroundCompat(buildNotification(text))
                UrduVoiceSpeaker.announce(
                    context = applicationContext,
                    text = text,
                    settings = settings,
                    force = force,
                    romanFallback = roman
                )
            }
        }

        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startForegroundCompat(notification: Notification) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Exception) {
            try {
                startForeground(NOTIFICATION_ID, notification)
            } catch (_: Exception) {
            }
        }
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "AwazPay Soundbox Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps Urdu payment voice alerts active when screen is locked"
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(statusText: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = PendingIntent.getActivity(this, 0, openIntent, pendingFlags)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("AwazPay Active")
            .setContentText(statusText)
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(contentIntent)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "awazpay_soundbox_channel"
        private const val NOTIFICATION_ID = 7081
        const val ACTION_KEEP_ALIVE = "com.awazpay.awazpay.ACTION_KEEP_ALIVE"
        const val ACTION_SPEAK = "com.awazpay.awazpay.ACTION_SPEAK"
        const val ACTION_STOP = "com.awazpay.awazpay.ACTION_STOP"
        const val EXTRA_URDU_TEXT = "extra_urdu_text"
        const val EXTRA_ROMAN_FALLBACK = "extra_roman_fallback"
        const val EXTRA_FORCE = "extra_force"

        fun syncWithSettings(context: Context) {
            val settings = AwazPayPrefs.getSettings(context)
            if (settings.masterEnabled) {
                ensureRunning(context)
            } else {
                stop(context)
            }
        }

        fun ensureRunning(context: Context) {
            try {
                val intent = Intent(context, AwazForegroundService::class.java).apply {
                    action = ACTION_KEEP_ALIVE
                }
                ContextCompat.startForegroundService(context, intent)
            } catch (_: Exception) {
            }
        }

        fun speak(
            context: Context,
            urduText: String,
            romanFallback: String?,
            force: Boolean = false
        ) {
            try {
                val intent = Intent(context, AwazForegroundService::class.java).apply {
                    action = ACTION_SPEAK
                    putExtra(EXTRA_URDU_TEXT, urduText)
                    putExtra(EXTRA_ROMAN_FALLBACK, romanFallback)
                    putExtra(EXTRA_FORCE, force)
                }
                ContextCompat.startForegroundService(context, intent)
            } catch (_: Exception) {
                // Direct fallback if foreground service start is restricted by OEM
                val settings = AwazPayPrefs.getSettings(context)
                UrduVoiceSpeaker.announce(
                    context = context,
                    text = urduText,
                    settings = settings,
                    force = force,
                    romanFallback = romanFallback
                )
            }
        }

        fun stop(context: Context) {
            try {
                val intent = Intent(context, AwazForegroundService::class.java).apply {
                    action = ACTION_STOP
                }
                context.startService(intent)
            } catch (_: Exception) {
            }
        }
    }
}
