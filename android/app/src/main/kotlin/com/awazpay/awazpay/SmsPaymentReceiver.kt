package com.awazpay.awazpay

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

class SmsPaymentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent == null) return
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val settings = AwazPayPrefs.getSettings(context)
        if (!settings.masterEnabled || !settings.smsEnabled) return

        val messages = try {
            Telephony.Sms.Intents.getMessagesFromIntent(intent)
        } catch (_: Exception) {
            return
        }
        if (messages.isEmpty()) return

        val sender = messages.firstOrNull()?.displayOriginatingAddress ?: ""
        val fullBody = buildString {
            for (msg in messages) {
                append(msg.displayMessageBody ?: "")
            }
        }

        val payment = PaymentParser.parseSms(sender, fullBody, settings) ?: return

        if (AwazPayPrefs.isDuplicateAndRecord(
                context,
                payment.fingerprint(),
                settings.duplicateCooldownSeconds
            )
        ) {
            return
        }

        AwazPayPrefs.addTransaction(context, payment.toJsonObject())
        PaymentEventBridge.emitPayment(payment.toMap())
        val romanFallback = PaymentParser.buildRomanAnnouncement(
            walletName = payment.walletName,
            amount = payment.amount,
            sender = if (settings.announceSender) payment.sender else null
        )
        AwazForegroundService.speak(
            context = context,
            urduText = payment.urduAnnouncement,
            romanFallback = romanFallback,
            force = false
        )
    }
}
