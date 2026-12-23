package com.awazpay.awazpay

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.awazpay.app/native"
    private val eventChannelName = "com.awazpay.app/payments"
    private val smsPermissionRequestCode = 4021

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        UrduVoiceSpeaker.ensureInitialized(applicationContext)
        AwazForegroundService.syncWithSettings(applicationContext)
        requestPostNotificationsIfNeeded()

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(PaymentEventBridge)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getServiceStatus" -> {
                        val tts = UrduVoiceSpeaker.getTtsStatus(applicationContext)
                        result.success(
                            mapOf(
                                "platform" to "android",
                                "notificationListenerEnabled" to isNotificationListenerEnabled(),
                                "smsPermissionGranted" to hasSmsPermission(),
                                "batteryOptimizationIgnored" to isBatteryOptimizationIgnored(),
                                "ttsInitialized" to (tts["initialized"] ?: false),
                                "urduVoiceAvailable" to (tts["urduAvailable"] ?: false),
                                "offlineUrduReady" to (tts["offlineUrduReady"] ?: false),
                                "activeLocale" to (tts["activeLocale"] ?: "ur-PK"),
                                "enginePackage" to (tts["enginePackage"] ?: ""),
                                "alarmVolume" to (tts["alarmVolume"] ?: ""),
                                "musicVolume" to (tts["musicVolume"] ?: "")
                            )
                        )
                    }

                    "openNotificationListenerSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "requestSmsPermission" -> {
                        if (hasSmsPermission()) {
                            result.success(true)
                        } else {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(
                                    Manifest.permission.RECEIVE_SMS,
                                    Manifest.permission.READ_SMS
                                ),
                                smsPermissionRequestCode
                            )
                            result.success(false)
                        }
                    }

                    "requestIgnoreBatteryOptimization" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                    data = Uri.parse("package:$packageName")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "openTtsSettings" -> {
                        try {
                            val intent = Intent("com.android.settings.TTS_SETTINGS")
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "getSettings" -> {
                        result.success(AwazPayPrefs.getSettings(applicationContext).toMap())
                    }

                    "saveSettings" -> {
                        val map = call.arguments as? Map<*, *>
                        if (map != null) {
                            val settings = PaymentSettings.fromMap(map)
                            AwazPayPrefs.saveSettings(applicationContext, settings)
                            AwazForegroundService.syncWithSettings(applicationContext)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }

                    "getTransactionsJson" -> {
                        result.success(AwazPayPrefs.getTransactionsJson(applicationContext))
                    }

                    "deleteTransaction" -> {
                        val id = call.argument<String>("id")
                        if (!id.isNullOrBlank()) {
                            AwazPayPrefs.deleteTransaction(applicationContext, id)
                        }
                        result.success(true)
                    }

                    "clearTransactions" -> {
                        AwazPayPrefs.clearTransactions(applicationContext)
                        result.success(true)
                    }

                    "speakUrdu" -> {
                        val text = call.argument<String>("text") ?: ""
                        val romanFallback = call.argument<String>("romanFallback")
                        if (text.isNotBlank()) {
                            val settings = AwazPayPrefs.getSettings(applicationContext)
                            UrduVoiceSpeaker.announce(
                                applicationContext,
                                text,
                                settings,
                                force = true,
                                romanFallback = romanFallback
                            )
                        }
                        result.success(true)
                    }

                    "stopSpeaking" -> {
                        UrduVoiceSpeaker.stop()
                        result.success(true)
                    }

                    "simulatePayment" -> {
                        val walletId = call.argument<String>("walletId") ?: "jazzcash"
                        val walletName = call.argument<String>("walletName") ?: "JazzCash"
                        val amount = call.argument<Double>("amount") ?: 500.0
                        val sender = call.argument<String>("sender")?.trim()?.ifBlank { null }
                        val source = call.argument<String>("source") ?: "simulation"
                        val settings = AwazPayPrefs.getSettings(applicationContext)
                        val urduName = PaymentParser.walletUrduName(walletId, walletName)
                        val announcement = PaymentParser.buildUrduAnnouncement(
                            walletNameUrdu = urduName,
                            amount = amount,
                            sender = if (settings.announceSender) sender else null
                        )
                        val rawAmount = if (amount % 1.0 == 0.0) amount.toLong().toString() else amount.toString()
                        val rawText = if (sender != null) {
                            "You have received Rs. $rawAmount from $sender in your $walletName account."
                        } else {
                            "You have received Rs. $rawAmount in your $walletName account."
                        }

                        val payment = ParsedPayment(
                            id = UUID.randomUUID().toString(),
                            walletId = walletId,
                            walletName = walletName,
                            walletNameUrdu = urduName,
                            amount = amount,
                            currency = "PKR",
                            sender = sender,
                            source = source,
                            rawTitle = walletName,
                            rawText = rawText,
                            packageName = "com.awazpay.simulator",
                            urduAnnouncement = announcement,
                            timestampMs = System.currentTimeMillis()
                        )
                        AwazPayPrefs.addTransaction(applicationContext, payment.toJsonObject())
                        PaymentEventBridge.emitPayment(payment.toMap())
                        val romanFallback = PaymentParser.buildRomanAnnouncement(
                            walletName = walletName,
                            amount = amount,
                            sender = if (settings.announceSender) sender else null
                        )
                        UrduVoiceSpeaker.announce(
                            applicationContext,
                            announcement,
                            settings,
                            force = true,
                            romanFallback = romanFallback
                        )
                        result.success(payment.toMap())
                    }

                    "scheduleLockScreenTest" -> {
                        val delaySeconds = (call.argument<Int>("delaySeconds") ?: 10).coerceIn(3, 60)
                        val triggerAt = System.currentTimeMillis() + (delaySeconds * 1000L)
                        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val intent = Intent(this, LockScreenTestReceiver::class.java)
                        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                        } else {
                            PendingIntent.FLAG_UPDATE_CURRENT
                        }
                        val pi = PendingIntent.getBroadcast(this, 7099, intent, pendingFlags)
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                            } else {
                                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                            }
                            AwazDiagnostics.log(applicationContext, "Scheduled lock test in ${delaySeconds}s")
                            result.success(true)
                        } catch (e: Exception) {
                            AwazDiagnostics.log(applicationContext, "Lock test schedule err: ${e.message}")
                            result.success(false)
                        }
                    }

                    "getDiagnostics" -> {
                        result.success(AwazDiagnostics.snapshot(applicationContext))
                    }

                    "clearDiagnostics" -> {
                        AwazDiagnostics.clearLogs(applicationContext)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        val expected = ComponentName(this, PaymentNotificationListenerService::class.java).flattenToString()
        return flat.split(":").any { it.equals(expected, ignoreCase = true) || it.contains(packageName) }
    }

    private fun hasSmsPermission(): Boolean {
        val receiveGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECEIVE_SMS
        ) == PackageManager.PERMISSION_GRANTED
        return receiveGranted
    }

    private fun isBatteryOptimizationIgnored(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun requestPostNotificationsIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    4022
                )
            }
        }
    }
}
