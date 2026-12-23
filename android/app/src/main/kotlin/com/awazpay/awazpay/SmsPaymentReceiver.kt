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
            AwazDiagnostics.log(context, "Skipped dup SMS ${payment.walletName} ${payment.amount}")
            return
        }

        // Keep broadcast receiver alive while speech plays when screen is locked!
        val pendingResult = goAsync()
        AwazPayPrefs.addTransaction(context, payment.toJsonObject())
        PaymentEventBridge.emitPayment(payment.toMap())
        AwazDiagnostics.log(context, "SMS ${payment.walletName} Rs.${payment.amount.toLong()}")

        val romanFallback = PaymentParser.buildRomanAnnouncement(
            walletName = payment.walletName,
            amount = payment.amount,
            sender = if (settings.announceSender) payment.sender else null
        )

        UrduVoiceSpeaker.announce(
            context = context,
            text = payment.urduAnnouncement,
            settings = settings,
            romanFallback = romanFallback,
            onFinished = {
                try {
                    pendingResult.finish()
                } catch (_: Exception) {
                }
            }
        )
    }
}
