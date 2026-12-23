package com.awazpay.awazpay

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

data class PaymentSettings(
    val masterEnabled: Boolean = true,
    val smsEnabled: Boolean = true,
    val enabledWallets: Set<String> = setOf(
        "jazzcash",
        "easypaisa",
        "sadapay",
        "nayapay",
        "raast",
        "bank",
        "custom"
    ),
    val customPackages: List<String> = emptyList(),
    val customKeywords: List<String> = emptyList(),
    val speechRate: Float = 1.12f,
    val chimeEnabled: Boolean = true,
    val announceSender: Boolean = true,
    val boostVolume: Boolean = true,
    val extraLoudBoost: Boolean = true,
    val targetVolumePercent: Int = 100,
    val repeatCount: Int = 1,
    val minAmount: Double = 0.0,
    val duplicateCooldownSeconds: Int = 20,
    val quietHoursEnabled: Boolean = false,
    val quietStartHour: Int = 23,
    val quietEndHour: Int = 7,
    val settingsVersion: Int = 2
) {
    fun toJsonObject(): JSONObject {
        return JSONObject().apply {
            put("masterEnabled", masterEnabled)
            put("smsEnabled", smsEnabled)
            put("enabledWallets", JSONArray(enabledWallets.toList()))
            put("customPackages", JSONArray(customPackages))
            put("customKeywords", JSONArray(customKeywords))
            put("speechRate", speechRate.toDouble())
            put("chimeEnabled", chimeEnabled)
            put("announceSender", announceSender)
            put("boostVolume", boostVolume)
            put("extraLoudBoost", extraLoudBoost)
            put("targetVolumePercent", targetVolumePercent)
            put("repeatCount", repeatCount)
            put("minAmount", minAmount)
            put("duplicateCooldownSeconds", duplicateCooldownSeconds)
            put("quietHoursEnabled", quietHoursEnabled)
            put("quietStartHour", quietStartHour)
            put("quietEndHour", quietEndHour)
            put("settingsVersion", settingsVersion)
        }
    }

    fun toMap(): Map<String, Any> {
        return mapOf(
            "masterEnabled" to masterEnabled,
            "smsEnabled" to smsEnabled,
            "enabledWallets" to enabledWallets.toList(),
            "customPackages" to customPackages,
            "customKeywords" to customKeywords,
            "speechRate" to speechRate.toDouble(),
            "chimeEnabled" to chimeEnabled,
            "announceSender" to announceSender,
            "boostVolume" to boostVolume,
            "extraLoudBoost" to extraLoudBoost,
            "targetVolumePercent" to targetVolumePercent,
            "repeatCount" to repeatCount,
            "minAmount" to minAmount,
            "duplicateCooldownSeconds" to duplicateCooldownSeconds,
            "quietHoursEnabled" to quietHoursEnabled,
            "quietStartHour" to quietStartHour,
            "quietEndHour" to quietEndHour,
            "settingsVersion" to settingsVersion
        )
    }

    fun isInQuietHours(): Boolean {
        if (!quietHoursEnabled) return false
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return if (quietStartHour == quietEndHour) {
            false
        } else if (quietStartHour < quietEndHour) {
            hour in quietStartHour until quietEndHour
        } else {
            hour >= quietStartHour || hour < quietEndHour
        }
    }

    companion object {
        fun fromJson(raw: String?): PaymentSettings {
            if (raw.isNullOrBlank()) return PaymentSettings()
            return try {
                val obj = JSONObject(raw)
                val wallets = mutableSetOf<String>()
                val walletsArr = obj.optJSONArray("enabledWallets")
                if (walletsArr != null) {
                    for (i in 0 until walletsArr.length()) {
                        wallets.add(walletsArr.optString(i))
                    }
                } else {
                    wallets.addAll(PaymentSettings().enabledWallets)
                }

                val packages = mutableListOf<String>()
                obj.optJSONArray("customPackages")?.let { arr ->
                    for (i in 0 until arr.length()) {
                        val value = arr.optString(i).trim()
                        if (value.isNotEmpty()) packages.add(value)
                    }
                }

                val keywords = mutableListOf<String>()
                obj.optJSONArray("customKeywords")?.let { arr ->
                    for (i in 0 until arr.length()) {
                        val value = arr.optString(i).trim()
                        if (value.isNotEmpty()) keywords.add(value)
                    }
                }

                val savedVersion = obj.optInt("settingsVersion", 1)
                val rawRate = obj.optDouble("speechRate", 1.12).toFloat()
                val rawVol = obj.optInt("targetVolumePercent", 100)
                val migratedRate = if (savedVersion < 2 && rawRate <= 1.0f) 1.12f else rawRate
                val migratedVol = if (savedVersion < 2 && rawVol < 100) 100 else rawVol

                PaymentSettings(
                    masterEnabled = obj.optBoolean("masterEnabled", true),
                    smsEnabled = obj.optBoolean("smsEnabled", true),
                    enabledWallets = wallets,
                    customPackages = packages,
                    customKeywords = keywords,
                    speechRate = migratedRate.coerceIn(0.6f, 1.5f),
                    chimeEnabled = obj.optBoolean("chimeEnabled", true),
                    announceSender = obj.optBoolean("announceSender", true),
                    boostVolume = if (savedVersion < 2) true else obj.optBoolean("boostVolume", true),
                    extraLoudBoost = obj.optBoolean("extraLoudBoost", true),
                    targetVolumePercent = migratedVol.coerceIn(10, 100),
                    repeatCount = obj.optInt("repeatCount", 1).coerceIn(1, 2),
                    minAmount = obj.optDouble("minAmount", 0.0).coerceAtLeast(0.0),
                    duplicateCooldownSeconds = obj.optInt("duplicateCooldownSeconds", 20).coerceIn(3, 120),
                    quietHoursEnabled = obj.optBoolean("quietHoursEnabled", false),
                    quietStartHour = obj.optInt("quietStartHour", 23).coerceIn(0, 23),
                    quietEndHour = obj.optInt("quietEndHour", 7).coerceIn(0, 23),
                    settingsVersion = 2
                )
            } catch (_: Exception) {
                PaymentSettings()
            }
        }

        fun fromMap(map: Map<*, *>): PaymentSettings {
            val defaults = PaymentSettings()
            val wallets = (map["enabledWallets"] as? List<*>)
                ?.mapNotNull { it?.toString()?.trim()?.lowercase() }
                ?.filter { it.isNotEmpty() }
                ?.toSet()
                ?: defaults.enabledWallets

            val customPackages = (map["customPackages"] as? List<*>)
                ?.mapNotNull { it?.toString()?.trim() }
                ?.filter { it.isNotEmpty() }
                ?: defaults.customPackages

            val customKeywords = (map["customKeywords"] as? List<*>)
                ?.mapNotNull { it?.toString()?.trim() }
                ?.filter { it.isNotEmpty() }
                ?: defaults.customKeywords

            return PaymentSettings(
                masterEnabled = (map["masterEnabled"] as? Boolean) ?: defaults.masterEnabled,
                smsEnabled = (map["smsEnabled"] as? Boolean) ?: defaults.smsEnabled,
                enabledWallets = wallets,
                customPackages = customPackages,
                customKeywords = customKeywords,
                speechRate = ((map["speechRate"] as? Number)?.toFloat() ?: defaults.speechRate).coerceIn(0.6f, 1.5f),
                chimeEnabled = (map["chimeEnabled"] as? Boolean) ?: defaults.chimeEnabled,
                announceSender = (map["announceSender"] as? Boolean) ?: defaults.announceSender,
                boostVolume = (map["boostVolume"] as? Boolean) ?: defaults.boostVolume,
                extraLoudBoost = (map["extraLoudBoost"] as? Boolean) ?: defaults.extraLoudBoost,
                targetVolumePercent = ((map["targetVolumePercent"] as? Number)?.toInt() ?: defaults.targetVolumePercent).coerceIn(10, 100),
                repeatCount = ((map["repeatCount"] as? Number)?.toInt() ?: defaults.repeatCount).coerceIn(1, 2),
                minAmount = ((map["minAmount"] as? Number)?.toDouble() ?: defaults.minAmount).coerceAtLeast(0.0),
                duplicateCooldownSeconds = ((map["duplicateCooldownSeconds"] as? Number)?.toInt() ?: defaults.duplicateCooldownSeconds).coerceIn(3, 120),
                quietHoursEnabled = (map["quietHoursEnabled"] as? Boolean) ?: defaults.quietHoursEnabled,
                quietStartHour = ((map["quietStartHour"] as? Number)?.toInt() ?: defaults.quietStartHour).coerceIn(0, 23),
                quietEndHour = ((map["quietEndHour"] as? Number)?.toInt() ?: defaults.quietEndHour).coerceIn(0, 23),
                settingsVersion = 2
            )
        }
    }
}

object AwazPayPrefs {
    private const val PREFS_NAME = "awazpay_prefs"
    private const val KEY_SETTINGS = "settings_json"
    private const val KEY_TRANSACTIONS = "transactions_json"
    private const val KEY_RECENT_HASHES = "recent_hashes_json"
    private const val MAX_TRANSACTIONS = 500

    private fun prefs(context: Context): SharedPreferences {
        return context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    @Synchronized
    fun getSettings(context: Context): PaymentSettings {
        val raw = prefs(context).getString(KEY_SETTINGS, null)
        return PaymentSettings.fromJson(raw)
    }

    @Synchronized
    fun saveSettings(context: Context, settings: PaymentSettings) {
        prefs(context).edit()
            .putString(KEY_SETTINGS, settings.toJsonObject().toString())
            .apply()
    }

    @Synchronized
    fun getTransactionsJson(context: Context): String {
        return prefs(context).getString(KEY_TRANSACTIONS, "[]") ?: "[]"
    }

    @Synchronized
    fun saveTransactionsJson(context: Context, jsonArrayString: String) {
        prefs(context).edit()
            .putString(KEY_TRANSACTIONS, jsonArrayString)
            .apply()
    }

    @Synchronized
    fun addTransaction(context: Context, tx: JSONObject) {
        val current = try {
            JSONArray(getTransactionsJson(context))
        } catch (_: Exception) {
            JSONArray()
        }
        val updated = JSONArray()
        updated.put(tx)
        val limit = minOf(current.length(), MAX_TRANSACTIONS - 1)
        for (i in 0 until limit) {
            current.optJSONObject(i)?.let { updated.put(it) }
        }
        saveTransactionsJson(context, updated.toString())
    }

    @Synchronized
    fun deleteTransaction(context: Context, id: String) {
        val current = try {
            JSONArray(getTransactionsJson(context))
        } catch (_: Exception) {
            JSONArray()
        }
        val updated = JSONArray()
        for (i in 0 until current.length()) {
            val item = current.optJSONObject(i) ?: continue
            if (item.optString("id") != id) {
                updated.put(item)
            }
        }
        saveTransactionsJson(context, updated.toString())
    }

    @Synchronized
    fun clearTransactions(context: Context) {
        saveTransactionsJson(context, "[]")
    }

    /**
     * Checks whether the same wallet + amount (or identical raw text) was already
     * processed within [cooldownSeconds]. Prevents double announcements when both
     * an app notification and an SMS arrive for the same payment.
     */
    @Synchronized
    fun isDuplicateAndRecord(context: Context, fingerprint: String, cooldownSeconds: Int): Boolean {
        val now = System.currentTimeMillis()
        val windowMs = cooldownSeconds * 1000L
        val raw = prefs(context).getString(KEY_RECENT_HASHES, "{}") ?: "{}"
        val obj = try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }

        val pruned = JSONObject()
        var duplicate = false
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val ts = obj.optLong(k, 0L)
            if (now - ts < windowMs) {
                pruned.put(k, ts)
                if (k == fingerprint) {
                    duplicate = true
                }
            }
        }

        if (!duplicate) {
            pruned.put(fingerprint, now)
        }
        prefs(context).edit().putString(KEY_RECENT_HASHES, pruned.toString()).apply()
        return duplicate
    }
}
