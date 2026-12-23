package com.awazpay.awazpay

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Fired 10 seconds after the user presses "Lock Screen Test" so they can verify
 * AwazPay wakes the CPU and speaks loudly even with the screen completely off.
 */
class LockScreenTestReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null) return
        val pendingResult = goAsync()
        val settings = AwazPayPrefs.getSettings(context)
        AwazDiagnostics.log(context, "10s Lock Test alarm fired!")

        val urdu = PaymentParser.buildUrduAnnouncement(
            walletNameUrdu = "جاز کیش",
            amount = 500.0,
            sender = if (settings.announceSender) "احمد" else null
        )
        val roman = PaymentParser.buildRomanAnnouncement(
            walletName = "JazzCash",
            amount = 500.0,
            sender = if (settings.announceSender) "Ahmed" else null
        )

        UrduVoiceSpeaker.announce(
            context = context,
            text = urdu,
            settings = settings,
            force = true,
            romanFallback = roman,
            onFinished = {
                try {
                    pendingResult.finish()
                } catch (_: Exception) {
                }
            }
        )
    }
}
