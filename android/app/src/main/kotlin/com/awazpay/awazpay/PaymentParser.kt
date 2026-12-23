package com.awazpay.awazpay

import org.json.JSONObject
import java.util.Locale
import java.util.UUID
import java.util.regex.Pattern

data class ParsedPayment(
    val id: String,
    val walletId: String,
    val walletName: String,
    val walletNameUrdu: String,
    val amount: Double,
    val currency: String,
    val sender: String?,
    val source: String,
    val rawTitle: String,
    val rawText: String,
    val packageName: String,
    val urduAnnouncement: String,
    val timestampMs: Long
) {
    fun toJsonObject(): JSONObject {
        return JSONObject().apply {
            put("id", id)
            put("walletId", walletId)
            put("walletName", walletName)
            put("walletNameUrdu", walletNameUrdu)
            put("amount", amount)
            put("currency", currency)
            put("sender", sender ?: "")
            put("source", source)
            put("rawTitle", rawTitle)
            put("rawText", rawText)
            put("packageName", packageName)
            put("urduAnnouncement", urduAnnouncement)
            put("timestampMs", timestampMs)
        }
    }

    fun toMap(): Map<String, Any> {
        return mapOf(
            "id" to id,
            "walletId" to walletId,
            "walletName" to walletName,
            "walletNameUrdu" to walletNameUrdu,
            "amount" to amount,
            "currency" to currency,
            "sender" to (sender ?: ""),
            "source" to source,
            "rawTitle" to rawTitle,
            "rawText" to rawText,
            "packageName" to packageName,
            "urduAnnouncement" to urduAnnouncement,
            "timestampMs" to timestampMs
        )
    }

    fun fingerprint(): String {
        val rounded = String.format(Locale.US, "%.2f", amount)
        return "${walletId}_${rounded}"
    }
}

data class WalletMatch(
    val id: String,
    val name: String,
    val urduName: String
)

object PaymentParser {
    private val smsPackages = setOf(
        "com.google.android.apps.messaging",
        "com.samsung.android.messaging",
        "com.android.mms",
        "com.miui.sms",
        "com.coloros.mms",
        "com.oneplus.mms",
        "com.vivo.mms",
        "com.transsion.mms"
    )

    private val packageToWallet = mapOf(
        "com.techlogix.mobilinkcustomer" to WalletMatch("jazzcash", "JazzCash", "جاز کیش"),
        "com.jazzcash.merchant" to WalletMatch("jazzcash", "JazzCash Business", "جاز کیش"),
        "pk.com.telenor.phoenix" to WalletMatch("easypaisa", "Easypaisa", "ایزی پیسہ"),
        "pk.com.telenor.easypaisamerchant" to WalletMatch("easypaisa", "Easypaisa Merchant", "ایزی پیسہ"),
        "com.sadapay.app" to WalletMatch("sadapay", "SadaPay", "سادہ پے"),
        "com.nayapay.app" to WalletMatch("nayapay", "NayaPay", "نیا پے"),
        "com.ufone.upaisa" to WalletMatch("bank", "UPaisa", "یو پیسہ"),
        "com.jsbl.zindigi" to WalletMatch("bank", "Zindigi", "زندگی"),
        "com.ofss.digx.mobile.android.meezan" to WalletMatch("bank", "Meezan Bank", "میزان بینک"),
        "com.hbl.hblmobilebanking" to WalletMatch("bank", "HBL", "ایچ بی ایل"),
        "com.hbl.konnect" to WalletMatch("bank", "HBL Konnect", "ایچ بی ایل کونیکٹ"),
        "app.com.brd" to WalletMatch("bank", "UBL Digital", "یو بی ایل"),
        "com.base.bankalfalah" to WalletMatch("bank", "Bank Alfalah", "بینک الفلاح"),
        "com.mcb.live" to WalletMatch("bank", "MCB Live", "ایم سی بی"),
        "com.alliedbank.myabl" to WalletMatch("bank", "Allied Bank", "الائیڈ بینک"),
        "com.faysalbank.digibank" to WalletMatch("bank", "Faysal Digibank", "فیصل بینک"),
        "com.askaribank.digital" to WalletMatch("bank", "Askari Bank", "عسکری بینک"),
        "com.bahl.mobilebanking" to WalletMatch("bank", "Bank AL Habib", "بینک الحبیب"),
        "com.sc.pk.mobile" to WalletMatch("bank", "Standard Chartered", "اسٹینڈرڈ چارٹرڈ")
    )

    private val keywordWallets = listOf(
        Pair(listOf("jazzcash", "jazz cash", "jazz-cash", "8558"), WalletMatch("jazzcash", "JazzCash", "جاز کیش")),
        Pair(listOf("easypaisa", "easy paisa", "easy-paisa", "3737"), WalletMatch("easypaisa", "Easypaisa", "ایزی پیسہ")),
        Pair(listOf("sadapay", "sada pay"), WalletMatch("sadapay", "SadaPay", "سادہ پے")),
        Pair(listOf("nayapay", "naya pay"), WalletMatch("nayapay", "NayaPay", "نیا پے")),
        Pair(listOf("raast"), WalletMatch("raast", "Raast", "راست")),
        Pair(listOf("meezan"), WalletMatch("bank", "Meezan Bank", "میزان بینک")),
        Pair(listOf("konnect"), WalletMatch("bank", "HBL Konnect", "ایچ بی ایل کونیکٹ")),
        Pair(listOf("hbl"), WalletMatch("bank", "HBL", "ایچ بی ایل")),
        Pair(listOf("ubl"), WalletMatch("bank", "UBL", "یو بی ایل")),
        Pair(listOf("alfalah"), WalletMatch("bank", "Bank Alfalah", "بینک الفلاح")),
        Pair(listOf("al habib", "bank al habib"), WalletMatch("bank", "Bank AL Habib", "بینک الحبیب")),
        Pair(listOf("habibmetro", "habib metro"), WalletMatch("bank", "HabibMetro", "حبیب میٹرو")),
        Pair(listOf("mcb"), WalletMatch("bank", "MCB", "ایم سی بی")),
        Pair(listOf("myabl", "allied bank", "abl"), WalletMatch("bank", "Allied Bank", "الائیڈ بینک")),
        Pair(listOf("faysal"), WalletMatch("bank", "Faysal Bank", "فیصل بینک")),
        Pair(listOf("askari"), WalletMatch("bank", "Askari Bank", "عسکری بینک")),
        Pair(listOf("zindigi"), WalletMatch("bank", "Zindigi", "زندگی")),
        Pair(listOf("upaisa", "u paisa"), WalletMatch("bank", "UPaisa", "یو پیسہ")),
        Pair(listOf("soneri"), WalletMatch("bank", "Soneri Bank", "سونیری بینک")),
        Pair(listOf("standard chartered", "scb"), WalletMatch("bank", "Standard Chartered", "اسٹینڈرڈ چارٹرڈ")),
        Pair(listOf("bank islami", "bankislami"), WalletMatch("bank", "BankIslami", "بینک اسلامی")),
        Pair(listOf("nbp", "national bank"), WalletMatch("bank", "NBP", "نیشنل بینک")),
        Pair(listOf("js bank"), WalletMatch("bank", "JS Bank", "جے ایس بینک"))
    )

    private val blockedKeywords = listOf(
        "otp", "one time password", "one-time password", "verification code",
        "verify code", "security code", "do not share", "never share",
        "login alert", "logged in", "mpin", "passcode", "pin code",
        "password reset", "discount", "cashback offer", "win rs", "loan offer",
        "pre-approved", "subscribe", "bundle activated", "package activated",
        "payment failed", "transaction failed", "declined", "unsuccessful",
        "insufficient balance", "failed to"
    )

    private val debitOnlyKeywords = listOf(
        "you sent", "you have sent", "you paid", "debited", "deducted",
        "withdrawn", "withdrawal", "purchase of", "spent", "charged",
        "transfer to", "bill payment successful", "easy load sent",
        "easyload sent", "mobile load", "bundle subscribed"
    )

    private val creditKeywords = listOf(
        "received", "credited", "deposited", "has sent you", "sent you",
        "you got", "incoming", "money in", "payment in", "funds received",
        "raast payment", "amount added", "wasool", "transfer from",
        "credited to your", "credited with", "deposited into"
    )

    private val amountNearCreditPattern = Pattern.compile(
        "(?:received|credited|deposited|sent\\s+you|you\\s+got|added|wasool|amount\\s+of|payment\\s+of|transfer\\s+of)[^0-9]{0,22}(?:rs\\.?|pkr|rupees|rp\\.?)\\s*([0-9][0-9,]*(?:\\.[0-9]{1,2})?)",
        Pattern.CASE_INSENSITIVE
    )

    private val amountBeforeCreditPattern = Pattern.compile(
        "(?:rs\\.?|pkr|rupees|rp\\.?)\\s*([0-9][0-9,]*(?:\\.[0-9]{1,2})?)[^0-9]{0,28}(?:received|credited|deposited|added|wasool|has\\s+been\\s+credited)",
        Pattern.CASE_INSENSITIVE
    )

    private val genericAmountPatterns = listOf(
        Pattern.compile("(?:rs\\.?|pkr|rupees)\\s*([0-9][0-9,]*(?:\\.[0-9]{1,2})?)", Pattern.CASE_INSENSITIVE),
        Pattern.compile("([0-9][0-9,]*(?:\\.[0-9]{1,2})?)\\s*(?:rs\\.?|pkr|rupees|/-)", Pattern.CASE_INSENSITIVE)
    )

    private val senderPatterns = listOf(
        Pattern.compile(
            "(?:from|by)\\s+([A-Za-z][A-Za-z0-9 .'-]{1,36}?)(?=\\s+(?:in|on|at|via|ref|tid|trx|txn|dated|with|into|to|your|new|bal|balance|account|a/c|ending|id|for|has|through|using|raast|iban)|[.,;\\n\\r]|$)",
            Pattern.CASE_INSENSITIVE
        ),
        Pattern.compile(
            "(?:^|[.;\\n\\r]\\s*)([A-Za-z][A-Za-z '-]{1,32}?)\\s+(?:has\\s+)?sent\\s+you",
            Pattern.CASE_INSENSITIVE
        )
    )

    fun parseNotification(
        packageName: String,
        title: String,
        text: String,
        settings: PaymentSettings
    ): ParsedPayment? {
        val pkgLower = packageName.lowercase(Locale.US)
        val combined = "$title $text".trim()
        if (combined.isBlank()) return null

        val isSmsApp = smsPackages.contains(pkgLower)
        if (isSmsApp && !settings.smsEnabled) return null

        val wallet = identifyWallet(pkgLower, combined, settings, isSmsSource = isSmsApp)
            ?: return null

        if (!settings.enabledWallets.contains(wallet.id)) return null

        return buildPayment(
            wallet = wallet,
            source = if (isSmsApp) "sms" else "notification",
            rawTitle = title,
            rawText = text,
            packageName = packageName,
            settings = settings
        )
    }

    fun parseSms(
        senderAddress: String,
        body: String,
        settings: PaymentSettings
    ): ParsedPayment? {
        if (!settings.smsEnabled) return null
        val combined = "$senderAddress $body".trim()
        if (combined.isBlank()) return null

        val wallet = identifyWallet("", combined, settings, isSmsSource = true)
            ?: return null

        if (!settings.enabledWallets.contains(wallet.id)) return null

        return buildPayment(
            wallet = wallet,
            source = "sms",
            rawTitle = senderAddress,
            rawText = body,
            packageName = "sms:$senderAddress",
            settings = settings
        )
    }

    private fun identifyWallet(
        packageNameLower: String,
        combinedText: String,
        settings: PaymentSettings,
        isSmsSource: Boolean
    ): WalletMatch? {
        val textLower = combinedText.lowercase(Locale.US)

        // 1. Direct package match for known Pakistani wallets / banks
        packageToWallet[packageNameLower]?.let { return it }

        // 2. Custom package match configured by the user
        if (packageNameLower.isNotEmpty() &&
            settings.customPackages.any { it.lowercase(Locale.US) == packageNameLower }
        ) {
            val label = packageNameLower.substringAfterLast('.').replaceFirstChar { it.uppercase() }
            return WalletMatch("custom", label, label)
        }

        // 3. Custom keyword match configured by the user
        for (keyword in settings.customKeywords) {
            if (keyword.isNotBlank() && textLower.contains(keyword.lowercase(Locale.US))) {
                return WalletMatch("custom", keyword, keyword)
            }
        }

        // 4. Known Pakistani wallets / Raast / Bank keywords (for SMS or aggregator notifications)
        for ((keywords, wallet) in keywordWallets) {
            for (kw in keywords) {
                if (kw.length <= 4) {
                    val wordRegex = Pattern.compile("\\b${Pattern.quote(kw)}\\b", Pattern.CASE_INSENSITIVE)
                    if (wordRegex.matcher(textLower).find()) return wallet
                } else if (textLower.contains(kw)) {
                    return wallet
                }
            }
        }

        // 5. Fallback for SMS notifications mentioning account/bank credit
        if (isSmsSource && (textLower.contains("a/c") || textLower.contains("account") || textLower.contains("iban"))) {
            return WalletMatch("bank", "Bank Alert", "بینک")
        }

        return null
    }

    private fun buildPayment(
        wallet: WalletMatch,
        source: String,
        rawTitle: String,
        rawText: String,
        packageName: String,
        settings: PaymentSettings
    ): ParsedPayment? {
        val combined = "$rawTitle. $rawText".trim()
        val lower = combined.lowercase(Locale.US)

        // Block OTP, login alerts, failed messages, and promos
        if (blockedKeywords.any { lower.contains(it) }) return null

        val hasCreditSignal = creditKeywords.any { lower.contains(it) }
        if (!hasCreditSignal) return null

        // Block pure debit/outgoing notifications
        val hasDebitSignal = debitOnlyKeywords.any { lower.contains(it) }
        if (hasDebitSignal && !lower.contains("received") && !lower.contains("credited") && !lower.contains("sent you")) {
            return null
        }

        val amount = extractAmount(combined) ?: return null
        if (amount <= 0.0 || amount < settings.minAmount) return null

        val sender = extractSender(rawText, wallet.name) ?: extractSender(combined, wallet.name)
        val announcement = buildUrduAnnouncement(
            walletNameUrdu = wallet.urduName,
            amount = amount,
            sender = if (settings.announceSender) sender else null
        )

        return ParsedPayment(
            id = UUID.randomUUID().toString(),
            walletId = wallet.id,
            walletName = wallet.name,
            walletNameUrdu = wallet.urduName,
            amount = amount,
            currency = "PKR",
            sender = sender,
            source = source,
            rawTitle = rawTitle,
            rawText = rawText,
            packageName = packageName,
            urduAnnouncement = announcement,
            timestampMs = System.currentTimeMillis()
        )
    }

    fun extractAmount(text: String): Double? {
        val nearMatcher = amountNearCreditPattern.matcher(text)
        if (nearMatcher.find()) {
            parseNumber(nearMatcher.group(1))?.let { if (it > 0) return it }
        }

        val beforeMatcher = amountBeforeCreditPattern.matcher(text)
        if (beforeMatcher.find()) {
            parseNumber(beforeMatcher.group(1))?.let { if (it > 0) return it }
        }

        for (pattern in genericAmountPatterns) {
            val matcher = pattern.matcher(text)
            if (matcher.find()) {
                parseNumber(matcher.group(1))?.let { if (it > 0) return it }
            }
        }
        return null
    }

    private fun parseNumber(raw: String?): Double? {
        if (raw.isNullOrBlank()) return null
        return raw.replace(",", "").toDoubleOrNull()
    }

    fun extractSender(text: String, walletName: String): String? {
        for (pattern in senderPatterns) {
            val matcher = pattern.matcher(text)
            if (matcher.find()) {
                val candidate = matcher.group(1)?.trim()
                    ?.replace(Regex("\\s+"), " ")
                    ?.trimEnd('.', ',', ':', ';', '-')
                    ?: continue
                val lower = candidate.lowercase(Locale.US)
                val isNoise = lower.length < 2 ||
                    lower == walletName.lowercase(Locale.US) ||
                    lower in setOf(
                        "jazzcash", "easypaisa", "sadapay", "nayapay",
                        "raast", "you", "your", "account", "bank", "the", "a",
                        "pkr", "rs", "transfer", "payment", "money", "alert",
                        "mobile", "wallet", "app"
                    )
                if (!isNoise) {
                    return candidate
                }
            }
        }
        return null
    }

    fun buildUrduAnnouncement(
        walletNameUrdu: String,
        amount: Double,
        sender: String?
    ): String {
        val whole = amount.toLong()
        val paisa = Math.round((amount - whole) * 100).toInt()
        val amountPart = if (paisa > 0) {
            "$whole روپے $paisa پیسے"
        } else {
            "$whole روپے"
        }

        return if (!sender.isNullOrBlank()) {
            "$walletNameUrdu پر $sender سے $amountPart وصول ہوئے"
        } else {
            "$walletNameUrdu سے $amountPart وصول ہوئے"
        }
    }

    fun buildRomanAnnouncement(
        walletName: String,
        amount: Double,
        sender: String?
    ): String {
        val whole = amount.toLong()
        val paisa = Math.round((amount - whole) * 100).toInt()
        val amountPart = if (paisa > 0) {
            "$whole rupees $paisa paisa"
        } else {
            "$whole rupees"
        }

        return if (!sender.isNullOrBlank()) {
            "$walletName par $sender se $amountPart wasool hue"
        } else {
            "$walletName se $amountPart wasool hue"
        }
    }

    fun walletUrduName(walletId: String, fallbackName: String): String {
        return when (walletId.lowercase(Locale.US)) {
            "jazzcash" -> "جاز کیش"
            "easypaisa" -> "ایزی پیسہ"
            "sadapay" -> "سادہ پے"
            "nayapay" -> "نیا پے"
            "raast" -> "راست"
            "bank" -> if (fallbackName.isNotBlank() && fallbackName != "Bank") fallbackName else "بینک"
            else -> fallbackName.ifBlank { "والیٹ" }
        }
    }
}
