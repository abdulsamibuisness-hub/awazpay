package com.awazpay.awazpay

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Lightweight on-device ring buffer of Soundbox events so users can see
 * whether NotificationListener, ForegroundService, and TTS actually fired
 * while the screen was locked.
 */
object AwazDiagnostics {
    private const val PREFS_NAME = "awazpay_diag_prefs"
    private const val KEY_LOGS = "diag_logs_json"
    private const val KEY_LISTENER_CONNECTED = "listener_connected_at"
    private const val KEY_LAST_SPEECH = "last_speech_at"
    private const val KEY_TTS_STATE = "tts_state"
    private const val MAX_LOGS = 25

    @Volatile
    var foregroundRunning: Boolean = false

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun nowStr(): String =
        SimpleDateFormat("HH:mm:ss", Locale.US).format(Date())

    @Synchronized
    fun log(context: Context, message: String) {
        try {
            val p = prefs(context)
            val arr = try {
                JSONArray(p.getString(KEY_LOGS, "[]") ?: "[]")
            } catch (_: Exception) {
                JSONArray()
            }
            val updated = JSONArray()
            updated.put("${nowStr()}  $message")
            val limit = minOf(arr.length(), MAX_LOGS - 1)
            for (i in 0 until limit) {
                val item = arr.optString(i)
                if (item.isNotEmpty()) updated.put(item)
            }
            p.edit().putString(KEY_LOGS, updated.toString()).apply()
        } catch (_: Exception) {
        }
    }

    fun markListenerConnected(context: Context) {
        prefs(context).edit().putString(KEY_LISTENER_CONNECTED, nowStr()).apply()
        log(context, "Listener connected")
    }

    fun markSpeechPlayed(context: Context, summary: String) {
        prefs(context).edit().putString(KEY_LAST_SPEECH, "${nowStr()} ($summary)").apply()
        log(context, "Spoke: $summary")
    }

    fun setTtsState(context: Context, state: String) {
        prefs(context).edit().putString(KEY_TTS_STATE, state).apply()
    }

    fun snapshot(context: Context): Map<String, Any> {
        val p = prefs(context)
        val logs = mutableListOf<String>()
        try {
            val arr = JSONArray(p.getString(KEY_LOGS, "[]") ?: "[]")
            for (i in 0 until arr.length()) {
                logs.add(arr.optString(i))
            }
        } catch (_: Exception) {
        }
        return mapOf(
            "foregroundRunning" to foregroundRunning,
            "listenerConnectedAt" to (p.getString(KEY_LISTENER_CONNECTED, "Never") ?: "Never"),
            "lastSpeechAt" to (p.getString(KEY_LAST_SPEECH, "None yet") ?: "None yet"),
            "ttsState" to (p.getString(KEY_TTS_STATE, "Not initialized") ?: "Not initialized"),
            "logs" to logs
        )
    }

    fun clearLogs(context: Context) {
        prefs(context).edit().putString(KEY_LOGS, "[]").apply()
    }
}
