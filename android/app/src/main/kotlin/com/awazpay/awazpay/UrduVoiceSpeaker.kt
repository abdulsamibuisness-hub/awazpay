package com.awazpay.awazpay

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import java.util.Locale
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

object UrduVoiceSpeaker : TextToSpeech.OnInitListener {
    private const val WAKE_LOCK_TAG = "AwazPay:PaymentSpeechWakeLock"
    private const val WAKE_LOCK_TIMEOUT_MS = 25_000L

    private var tts: TextToSpeech? = null
    private var initialized = false
    private var initializing = false
    private var activeLocaleLabel = "ur-PK"
    private var hasUrduVoice = false
    private var hasOfflineUrduVoice = false
    private val pendingQueue = mutableListOf<PendingSpeech>()
    private val previousVolumes = ConcurrentHashMap<String, Int>()
    private val focusRequests = ConcurrentHashMap<String, AudioFocusRequest>()
    private var appContext: Context? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var wakeLock: PowerManager.WakeLock? = null

    private data class PendingSpeech(
        val urduText: String,
        val romanFallback: String?,
        val speechRate: Float,
        val chimeEnabled: Boolean,
        val boostVolume: Boolean,
        val targetVolumePercent: Int,
        val repeatCount: Int
    )

    private val speechAudioAttributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    @Synchronized
    fun ensureInitialized(context: Context) {
        appContext = context.applicationContext
        if (initialized || initializing) return
        initializing = true
        try {
            tts = TextToSpeech(context.applicationContext, this)
        } catch (_: Exception) {
            initializing = false
        }
    }

    @Synchronized
    private fun acquireWakeLock(context: Context) {
        try {
            if (wakeLock == null) {
                val pm = context.applicationContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKE_LOCK_TAG).apply {
                    setReferenceCounted(false)
                }
            }
            wakeLock?.acquire(WAKE_LOCK_TIMEOUT_MS)
        } catch (_: Exception) {
        }
    }

    @Synchronized
    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        }
    }

    override fun onInit(status: Int) {
        initializing = false
        if (status != TextToSpeech.SUCCESS) {
            initialized = false
            releaseWakeLock()
            return
        }

        val engine = tts ?: return
        engine.setAudioAttributes(speechAudioAttributes)
        selectBestOfflineVoice(engine)

        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}
            override fun onDone(utteranceId: String?) {
                utteranceId?.let { cleanupAfterUtterance(it) }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                utteranceId?.let { cleanupAfterUtterance(it) }
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                utteranceId?.let { cleanupAfterUtterance(it) }
            }
        })

        initialized = true
        val queued = synchronized(this) {
            val copy = pendingQueue.toList()
            pendingQueue.clear()
            copy
        }
        queued.forEach { speakInternal(it) }
    }

    private fun cleanupAfterUtterance(utteranceId: String) {
        restoreVolumeIfNeeded(utteranceId)
        abandonAudioFocus(utteranceId)
        releaseWakeLock()
    }

    /**
     * Prefers an on-device (offline) Urdu voice (`!isNetworkConnectionRequired`) so
     * AwazPay speaks reliably with zero internet connection. Falls back to an offline
     * Hindi/English voice (using Roman Urdu phrasing) when Urdu data isn't installed yet.
     */
    private fun selectBestOfflineVoice(engine: TextToSpeech) {
        hasUrduVoice = false
        hasOfflineUrduVoice = false

        val allVoices: Set<Voice> = try {
            engine.voices ?: emptySet()
        } catch (_: Exception) {
            emptySet()
        }

        val offlineUrdu = allVoices
            .filter { it.locale.language.equals("ur", ignoreCase = true) && !it.isNetworkConnectionRequired }
            .sortedBy { voice ->
                when (voice.locale.country.uppercase(Locale.US)) {
                    "PK" -> 0
                    "IN" -> 1
                    else -> 2
                }
            }

        if (offlineUrdu.isNotEmpty()) {
            val picked = offlineUrdu.first()
            engine.voice = picked
            activeLocaleLabel = "${picked.locale.toLanguageTag()} (Offline)"
            hasUrduVoice = true
            hasOfflineUrduVoice = true
            return
        }

        val candidates = listOf(Locale("ur", "PK"), Locale("ur", "IN"), Locale("ur"))
        for (locale in candidates) {
            val result = engine.isLanguageAvailable(locale)
            if (result >= TextToSpeech.LANG_AVAILABLE) {
                engine.language = locale
                activeLocaleLabel = locale.toLanguageTag()
                hasUrduVoice = true
                return
            }
        }

        val offlineFallback = allVoices
            .filter { !it.isNetworkConnectionRequired }
            .sortedBy { voice ->
                val lang = voice.locale.language.lowercase(Locale.US)
                val country = voice.locale.country.uppercase(Locale.US)
                when {
                    lang == "hi" && country == "IN" -> 0
                    lang == "en" && country == "IN" -> 1
                    lang == "en" && country == "PK" -> 2
                    lang == "en" && country == "GB" -> 3
                    lang == "en" && country == "US" -> 4
                    lang == "en" -> 5
                    else -> 6
                }
            }
            .firstOrNull()

        if (offlineFallback != null) {
            engine.voice = offlineFallback
            activeLocaleLabel = "${offlineFallback.locale.toLanguageTag()} (Offline Fallback)"
        } else {
            val fallback = engine.voice?.locale ?: Locale.US
            activeLocaleLabel = fallback.toLanguageTag()
        }
    }

    fun getTtsStatus(context: Context): Map<String, Any> {
        ensureInitialized(context)
        val engine = tts
        if (initialized && engine != null) {
            selectBestOfflineVoice(engine)
        }
        val urPkResult = engine?.isLanguageAvailable(Locale("ur", "PK")) ?: TextToSpeech.LANG_MISSING_DATA
        val urInResult = engine?.isLanguageAvailable(Locale("ur", "IN")) ?: TextToSpeech.LANG_MISSING_DATA
        val urduAvailable = hasUrduVoice ||
            urPkResult >= TextToSpeech.LANG_AVAILABLE ||
            urInResult >= TextToSpeech.LANG_AVAILABLE
        return mapOf(
            "initialized" to initialized,
            "urduAvailable" to urduAvailable,
            "offlineUrduReady" to hasOfflineUrduVoice,
            "activeLocale" to activeLocaleLabel,
            "enginePackage" to (engine?.defaultEngine ?: "")
        )
    }

    fun announce(
        context: Context,
        text: String,
        settings: PaymentSettings,
        force: Boolean = false,
        romanFallback: String? = null
    ) {
        if (!force && (!settings.masterEnabled || settings.isInQuietHours())) return
        acquireWakeLock(context)
        ensureInitialized(context)

        val request = PendingSpeech(
            urduText = text,
            romanFallback = romanFallback,
            speechRate = settings.speechRate,
            chimeEnabled = settings.chimeEnabled,
            boostVolume = settings.boostVolume,
            targetVolumePercent = settings.targetVolumePercent,
            repeatCount = settings.repeatCount
        )
        if (!initialized) {
            synchronized(this) {
                pendingQueue.add(request)
            }
            return
        }
        speakInternal(request)
    }

    private fun speakInternal(request: PendingSpeech) {
        mainHandler.post {
            val ctx = appContext ?: return@post
            val engine = tts ?: return@post

            acquireWakeLock(ctx)
            val utteranceId = UUID.randomUUID().toString()
            requestAudioFocus(ctx, utteranceId)
            if (request.boostVolume) {
                boostAlarmVolume(ctx, utteranceId, request.targetVolumePercent)
            }

            if (request.chimeEnabled) {
                playPaymentChime()
            }

            val delayMs = if (request.chimeEnabled) 240L else 0L
            mainHandler.postDelayed({
                try {
                    engine.setAudioAttributes(speechAudioAttributes)
                    engine.setSpeechRate(request.speechRate.coerceIn(0.6f, 1.5f))
                    engine.setPitch(1.0f)

                    val spokenText = if (!hasUrduVoice && !request.romanFallback.isNullOrBlank()) {
                        request.romanFallback
                    } else {
                        request.urduText
                    }

                    val params = Bundle().apply {
                        putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_ALARM)
                        putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
                        putString(TextToSpeech.Engine.KEY_FEATURE_NETWORK_SYNTHESIS, "false")
                    }

                    val count = request.repeatCount.coerceIn(1, 2)
                    var lastResult = TextToSpeech.SUCCESS
                    for (i in 0 until count) {
                        val isLast = i == count - 1
                        val id = if (isLast) utteranceId else "${utteranceId}_$i"
                        val mode = if (i == 0) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
                        if (i > 0) {
                            engine.playSilentUtterance(400L, TextToSpeech.QUEUE_ADD, "${utteranceId}_gap_$i")
                        }
                        lastResult = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            engine.speak(spokenText, mode, params, id)
                        } else {
                            @Suppress("DEPRECATION")
                            engine.speak(spokenText, mode, null)
                        }
                    }

                    if (lastResult == TextToSpeech.ERROR) {
                        // TTS binding died in background: re-init and retry once
                        synchronized(this) {
                            initialized = false
                            initializing = false
                            pendingQueue.add(request)
                        }
                        cleanupAfterUtterance(utteranceId)
                        ensureInitialized(ctx)
                    } else {
                        // Safety release in case OEM engine never fires onDone
                        mainHandler.postDelayed({ cleanupAfterUtterance(utteranceId) }, 12_000L)
                    }
                } catch (_: Exception) {
                    cleanupAfterUtterance(utteranceId)
                }
            }, delayMs)
        }
    }

    private fun requestAudioFocus(context: Context, utteranceId: String) {
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                    .setAudioAttributes(speechAudioAttributes)
                    .setAcceptsDelayedFocusGain(false)
                    .build()
                focusRequests[utteranceId] = req
                audioManager.requestAudioFocus(req)
            } else {
                @Suppress("DEPRECATION")
                audioManager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
                )
            }
        } catch (_: Exception) {
        }
    }

    private fun abandonAudioFocus(utteranceId: String) {
        val ctx = appContext ?: return
        try {
            val audioManager = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                focusRequests.remove(utteranceId)?.let { audioManager.abandonAudioFocusRequest(it) }
            }
        } catch (_: Exception) {
        }
    }

    /**
     * Boosts STREAM_ALARM (matching USAGE_ALARM above) so payments announce loudly
     * even when the phone is locked, in Vibrate/Silent mode, or Media volume is low.
     */
    private fun boostAlarmVolume(context: Context, utteranceId: String, targetPercent: Int) {
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val stream = AudioManager.STREAM_ALARM
            val current = audioManager.getStreamVolume(stream)
            val max = audioManager.getStreamMaxVolume(stream)
            val target = ((max * targetPercent) / 100.0).toInt().coerceIn(1, max)
            if (current < target) {
                previousVolumes[utteranceId] = current
                audioManager.setStreamVolume(stream, target, 0)
            }
        } catch (_: Exception) {
        }
    }

    private fun restoreVolumeIfNeeded(utteranceId: String) {
        val prev = previousVolumes.remove(utteranceId) ?: return
        val ctx = appContext ?: return
        try {
            val audioManager = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audioManager.setStreamVolume(AudioManager.STREAM_ALARM, prev, 0)
        } catch (_: Exception) {
        }
    }

    private fun playPaymentChime() {
        try {
            val toneGen = ToneGenerator(AudioManager.STREAM_ALARM, 100)
            toneGen.startTone(ToneGenerator.TONE_PROP_ACK, 180)
            mainHandler.postDelayed({
                try {
                    toneGen.release()
                } catch (_: Exception) {
                }
            }, 300L)
        } catch (_: Exception) {
        }
    }

    fun stop() {
        try {
            tts?.stop()
        } catch (_: Exception) {
        }
        releaseWakeLock()
    }
}
