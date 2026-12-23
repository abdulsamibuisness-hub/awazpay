package com.awazpay.awazpay

import android.app.Notification
import android.content.ComponentName
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class PaymentNotificationListenerService : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        AwazForegroundService.syncWithSettings(applicationContext)
        UrduVoiceSpeaker.ensureInitialized(applicationContext)
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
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
        // Skip ongoing or group summary notifications
        if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
        if ((notification.flags and Notification.FLAG_ONGOING_EVENT) != 0) return

        val settings = AwazPayPrefs.getSettings(applicationContext)
        if (!settings.masterEnabled) return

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

        if (AwazPayPrefs.isDuplicateAndRecord(
                applicationContext,
                payment.fingerprint(),
                settings.duplicateCooldownSeconds
            )
        ) {
            return
        }

        AwazPayPrefs.addTransaction(applicationContext, payment.toJsonObject())
        PaymentEventBridge.emitPayment(payment.toMap())
        val romanFallback = PaymentParser.buildRomanAnnouncement(
            walletName = payment.walletName,
            amount = payment.amount,
            sender = if (settings.announceSender) payment.sender else null
        )
        AwazForegroundService.speak(
            context = applicationContext,
            urduText = payment.urduAnnouncement,
            romanFallback = romanFallback,
            force = false
        )
    }
}
