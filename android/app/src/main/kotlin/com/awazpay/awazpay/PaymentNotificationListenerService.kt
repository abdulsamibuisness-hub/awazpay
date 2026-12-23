package com.awazpay.awazpay

import android.app.Notification
import android.content.ComponentName
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class PaymentNotificationListenerService : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        AwazDiagnostics.markListenerConnected(applicationContext)
        AwazForegroundService.syncWithSettings(applicationContext)
        UrduVoiceSpeaker.ensureInitialized(applicationContext)
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        AwazDiagnostics.log(applicationContext, "Listener disconnected; rebinding")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                requestRebind(ComponentName(this, PaymentNotificationListenerService::class.java))
            } catch (_: Exception) {
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val packageName = sbn.packageName ?: return
        if (packageName == applicationContext.packageName) return

        val notification = sbn.notification ?: return
        if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
        if ((notification.flags and Notification.FLAG_ONGOING_EVENT) != 0) return

        val settings = AwazPayPrefs.getSettings(applicationContext)
        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
        val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString() ?: ""
        val body = listOf(bigText.ifBlank { normalText }, subText)
            .filter { it.isNotBlank() }
            .joinToString(" ")

        val payment = PaymentParser.parseNotification(
            packageName = packageName,
            title = title,
            text = body,
            settings = settings
        ) ?: return

        if (!settings.masterEnabled) {
            AwazDiagnostics.log(applicationContext, "Skipped ${payment.walletName} (master OFF)")
            return
        }

        if (AwazPayPrefs.isDuplicateAndRecord(
                applicationContext,
                payment.fingerprint(),
                settings.duplicateCooldownSeconds
            )
        ) {
            AwazDiagnostics.log(applicationContext, "Skipped duplicate ${payment.walletName} ${payment.amount}")
            return
        }

        AwazPayPrefs.addTransaction(applicationContext, payment.toJsonObject())
        PaymentEventBridge.emitPayment(payment.toMap())
        AwazDiagnostics.log(applicationContext, "Notif ${payment.walletName} Rs.${payment.amount.toLong()}")

        val romanFallback = PaymentParser.buildRomanAnnouncement(
            walletName = payment.walletName,
            amount = payment.amount,
            sender = if (settings.announceSender) payment.sender else null
        )

        // Speak DIRECTLY with WakeLock — never gate speech on startForegroundService()
        UrduVoiceSpeaker.announce(
            context = applicationContext,
            text = payment.urduAnnouncement,
            settings = settings,
            romanFallback = romanFallback
        )
        AwazForegroundService.syncWithSettings(applicationContext)
    }
}
