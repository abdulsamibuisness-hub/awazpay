package com.awazpay.awazpay

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.ToneGenerator
import android.media.audiofx.LoudnessEnhancer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import java.io.File
import java.util.Locale
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

object UrduVoiceSpeaker : TextToSpeech.OnInitListener {
    private const val WAKE_LOCK_TAG = "AwazPay:PaymentSpeechWakeLock"
    private const val WAKE_LOCK_TIMEOUT_MS = 30_000L
    private const val INIT_STUCK_TIMEOUT_MS = 5_000L

    private var tts: TextToSpeech? = null
    private var initialized = false
    private var initializing = false
    private var initializingSinceMs = 0L
    private var activeLocaleLabel = "ur-PK"
    private var hasUrduVoice = false
    private var hasOfflineUrduVoice = false

    private val pendingQueue = mutableListOf<PendingSpeech>()
    private val pendingFiles = ConcurrentHashMap<String, File>()
    private val pendingMeta = ConcurrentHashMap<String, PendingSpeech>()
    private val previousAlarmVolumes = ConcurrentHashMap<String, Int>()
    private val previousMusicVolumes = ConcurrentHashMap<String, Int>()
    private val focusRequests = ConcurrentHashMap<String, AudioFocusRequest>()
    private val finishCallbacks = ConcurrentHashMap<String, () -> Unit>()

    private var mediaPlayer: MediaPlayer? = null
    private var loudnessEnhancer: LoudnessEnhancer? = null
    private var appContext: Context? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var wakeLock: PowerManager.WakeLock? = null

    private data class PendingSpeech(
        val urduText: String,
        val romanFallback: String?,
        val speechRate: Float,
        val chimeEnabled: Boolean,
        val boostVolume: Boolean,
        val extraLoudBoost: Boolean,
        val targetVolumePercent: Int,
        val repeatCount: Int,
        val onFinished: (() -> Unit)?
    )

    private val speechAudioAttributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    @Synchronized
    fun ensureInitialized(context: Context) {
        val ctx = context.applicationContext
        appContext = ctx
        val now = System.currentTimeMillis()
        if (initialized) return
        if (initializing && (now - initializingSinceMs) < INIT_STUCK_TIMEOUT_MS) return

        // Reset if previous init hung in background / Doze
        if (initializing) {
            AwazDiagnostics.log(ctx, "TTS init timed out; retrying")
            try {
                tts?.shutdown()
            } catch (_: Exception) {
            }
            tts = null
        }

        initializing = true
        initializingSinceMs = now
        AwazDiagnostics.setTtsState(ctx, "Initializing…")
        try {
            tts = TextToSpeech(ctx, this)
        } catch (e: Exception) {
            initializing = false
            AwazDiagnostics.setTtsState(ctx, "Init error: ${e.message}")
            AwazDiagnostics.log(ctx, "TTS init exception: ${e.message}")
            flushCallbacksOnFailure()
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
        val ctx = appContext
        initializing = false
        if (status != TextToSpeech.SUCCESS) {
            initialized = false
            ctx?.let {
                AwazDiagnostics.setTtsState(it, "Init failed ($status)")
                AwazDiagnostics.log(it, "TTS onInit failed status=$status")
            }
            flushCallbacksOnFailure()
            releaseWakeLock()
            return
        }

        val engine = tts ?: return
        engine.setAudioAttributes(speechAudioAttributes)
        selectBestOfflineVoice(engine)

        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}

            override fun onDone(utteranceId: String?) {
                if (utteranceId == null) return
                val wavFile = pendingFiles.remove(utteranceId)
                val meta = pendingMeta.remove(utteranceId)
                if (wavFile != null && meta != null) {
                    if (wavFile.exists() && wavFile.length() > 44L) {
                        playWavWithLoudnessBoost(utteranceId, wavFile, meta)
                    } else {
                        wavFile.delete()
                        appContext?.let { AwazDiagnostics.log(it, "WAV empty; using direct speak") }
                        speakDirectFallback(utteranceId, meta)
                    }
                } else {
                    cleanupAfterUtterance(utteranceId)
                }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                handleUtteranceError(utteranceId, -1)
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                handleUtteranceError(utteranceId, errorCode)
            }
        })

        initialized = true
        ctx?.let {
            AwazDiagnostics.setTtsState(it, "Ready • $activeLocaleLabel")
            AwazDiagnostics.log(it, "TTS ready: $activeLocaleLabel")
        }

        val queued = synchronized(this) {
            val copy = pendingQueue.toList()
            pendingQueue.clear()
            copy
        }
        queued.forEach { speakInternal(it) }
    }

    private fun handleUtteranceError(utteranceId: String?, errorCode: Int) {
        if (utteranceId == null) return
        val wavFile = pendingFiles.remove(utteranceId)
        val meta = pendingMeta.remove(utteranceId)
        wavFile?.delete()
        if (meta != null) {
            appContext?.let { AwazDiagnostics.log(it, "Synth err $errorCode; direct speak") }
            speakDirectFallback(utteranceId, meta)
        } else {
            cleanupAfterUtterance(utteranceId)
        }
    }

    private fun flushCallbacksOnFailure() {
        val list = synchronized(this) {
            val copy = pendingQueue.toList()
            pendingQueue.clear()
            copy
        }
        list.forEach { it.onFinished?.invoke() }
    }

    private fun cleanupAfterUtterance(utteranceId: String) {
        releasePlayer()
        restoreVolumesIfNeeded(utteranceId)
        abandonAudioFocus(utteranceId)
        finishCallbacks.remove(utteranceId)?.invoke()
        releaseWakeLock()
    }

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
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val alarmCur = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
        val alarmMax = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
        val musicCur = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        val musicMax = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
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
            "enginePackage" to (engine?.defaultEngine ?: ""),
            "alarmVolume" to "$alarmCur/$alarmMax",
            "musicVolume" to "$musicCur/$musicMax"
        )
    }

    fun announce(
        context: Context,
        text: String,
        settings: PaymentSettings,
        force: Boolean = false,
        romanFallback: String? = null,
        onFinished: (() -> Unit)? = null
    ) {
        val ctx = context.applicationContext
        if (!force && (!settings.masterEnabled || settings.isInQuietHours())) {
            AwazDiagnostics.log(ctx, "Muted (master=${settings.masterEnabled}, quiet=${settings.isInQuietHours()})")
            onFinished?.invoke()
            return
        }

        acquireWakeLock(ctx)
        ensureInitialized(ctx)

        val request = PendingSpeech(
            urduText = text,
            romanFallback = romanFallback,
            speechRate = settings.speechRate,
            chimeEnabled = settings.chimeEnabled,
            boostVolume = settings.boostVolume,
            extraLoudBoost = settings.extraLoudBoost,
            targetVolumePercent = settings.targetVolumePercent,
            repeatCount = settings.repeatCount,
            onFinished = onFinished
        )

        if (!initialized) {
            AwazDiagnostics.log(ctx, "Queued payment; waiting for TTS init")
            synchronized(this) {
                pendingQueue.add(request)
            }
            return
        }
        speakInternal(request)
    }

    private fun spokenTextFor(request: PendingSpeech): String {
        return if (!hasUrduVoice && !request.romanFallback.isNullOrBlank()) {
            request.romanFallback
        } else {
            request.urduText
        }
    }

    private fun speakInternal(request: PendingSpeech) {
        mainHandler.post {
            val ctx = appContext ?: return@post
            val engine = tts ?: run {
                request.onFinished?.invoke()
                return@post
            }

            acquireWakeLock(ctx)
            val utteranceId = UUID.randomUUID().toString()
            request.onFinished?.let { finishCallbacks[utteranceId] = it }

            requestAudioFocus(ctx, utteranceId)
            if (request.boostVolume) {
                boostBothStreams(ctx, utteranceId, request.targetVolumePercent)
            }

            val spokenText = spokenTextFor(request)
            try {
                engine.setAudioAttributes(speechAudioAttributes)
                engine.setSpeechRate(request.speechRate.coerceIn(0.6f, 1.5f))
                engine.setPitch(1.0f)

                val wavFile = File(ctx.cacheDir, "awaz_$utteranceId.wav")
                val params = Bundle().apply {
                    putString(TextToSpeech.Engine.KEY_FEATURE_NETWORK_SYNTHESIS, "false")
                }

                pendingFiles[utteranceId] = wavFile
                pendingMeta[utteranceId] = request

                val result = engine.synthesizeToFile(spokenText, params, wavFile, utteranceId)
                if (result == TextToSpeech.ERROR) {
                    pendingFiles.remove(utteranceId)
                    pendingMeta.remove(utteranceId)
                    wavFile.delete()
                    AwazDiagnostics.log(ctx, "synthesizeToFile ERROR; retrying direct speak")
                    speakDirectFallback(utteranceId, request)
                } else {
                    // Safety fallback if engine stalls during synthesis in deep sleep
                    mainHandler.postDelayed({
                        val staleFile = pendingFiles.remove(utteranceId)
                        val staleMeta = pendingMeta.remove(utteranceId)
                        if (staleMeta != null) {
                            staleFile?.delete()
                            AwazDiagnostics.log(ctx, "Synth timeout; direct speak")
                            speakDirectFallback(utteranceId, staleMeta)
                        }
                    }, 4_000L)
                }
            } catch (e: Exception) {
                pendingFiles.remove(utteranceId)
                pendingMeta.remove(utteranceId)
                AwazDiagnostics.log(ctx, "Synth exception: ${e.message}")
                speakDirectFallback(utteranceId, request)
            }
        }
    }

    private fun playWavWithLoudnessBoost(utteranceId: String, wavFile: File, request: PendingSpeech) {
        mainHandler.post {
            val ctx = appContext ?: run {
                wavFile.delete()
                cleanupAfterUtterance(utteranceId)
                return@post
            }

            if (request.chimeEnabled) {
                playPaymentChime()
            }

            val delayMs = if (request.chimeEnabled) 210L else 0L
            mainHandler.postDelayed({
                try {
                    releasePlayer()
                    val player = MediaPlayer().apply {
                        setAudioAttributes(speechAudioAttributes)
                        setDataSource(wavFile.absolutePath)
                        setVolume(1.0f, 1.0f)
                        prepare()
                    }
                    mediaPlayer = player

                    if (request.extraLoudBoost && Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                        try {
                            loudnessEnhancer = LoudnessEnhancer(player.audioSessionId).apply {
                                setTargetGain(1400) // +14 dB hardware loudness boost!
                                enabled = true
                            }
                        } catch (_: Exception) {
                        }
                    }

                    var remaining = request.repeatCount.coerceIn(1, 2)
                    player.setOnCompletionListener {
                        remaining -= 1
                        if (remaining > 0) {
                            mainHandler.postDelayed({
                                try {
                                    player.seekTo(0)
                                    player.start()
                                } catch (_: Exception) {
                                    wavFile.delete()
                                    cleanupAfterUtterance(utteranceId)
                                }
                            }, 350L)
                        } else {
                            wavFile.delete()
                            AwazDiagnostics.markSpeechPlayed(ctx, "${spokenTextFor(request).take(28)} [+14dB]")
                            cleanupAfterUtterance(utteranceId)
                        }
                    }
                    player.setOnErrorListener { _, _, _ ->
                        wavFile.delete()
                        AwazDiagnostics.log(ctx, "MediaPlayer err; direct speak")
                        speakDirectFallback(utteranceId, request)
                        true
                    }
                    player.start()
                } catch (e: Exception) {
                    wavFile.delete()
                    AwazDiagnostics.log(ctx, "Play exception: ${e.message}")
                    speakDirectFallback(utteranceId, request)
                }
            }, delayMs)
        }
    }

    private fun speakDirectFallback(utteranceId: String, request: PendingSpeech) {
        mainHandler.post {
            val ctx = appContext ?: return@post
            val engine = tts ?: run {
                cleanupAfterUtterance(utteranceId)
                return@post
            }

            if (request.chimeEnabled) {
                playPaymentChime()
            }

            val delayMs = if (request.chimeEnabled) 220L else 0L
            mainHandler.postDelayed({
                try {
                    engine.setAudioAttributes(speechAudioAttributes)
                    engine.setSpeechRate(request.speechRate.coerceIn(0.6f, 1.5f))
                    engine.setPitch(1.0f)

                    val spokenText = spokenTextFor(request)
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
                            engine.playSilentUtterance(350L, TextToSpeech.QUEUE_ADD, "${utteranceId}_gap_$i")
                        }
                        lastResult = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            engine.speak(spokenText, mode, params, id)
                        } else {
                            @Suppress("DEPRECATION")
                            engine.speak(spokenText, mode, null)
                        }
                    }

                    if (lastResult == TextToSpeech.ERROR) {
                        AwazDiagnostics.log(ctx, "Direct speak ERROR; re-initializing TTS")
                        synchronized(this) {
                            initialized = false
                            initializing = false
                            pendingQueue.add(request.copy(onFinished = finishCallbacks.remove(utteranceId)))
                        }
                        ensureInitialized(ctx)
                    } else {
                        AwazDiagnostics.markSpeechPlayed(ctx, "${spokenText.take(28)} [TTS]")
                        mainHandler.postDelayed({ cleanupAfterUtterance(utteranceId) }, 10_000L)
                    }
                } catch (_: Exception) {
                    cleanupAfterUtterance(utteranceId)
                }
            }, delayMs)
        }
    }

    private fun releasePlayer() {
        try {
            loudnessEnhancer?.release()
        } catch (_: Exception) {
        }
        loudnessEnhancer = null
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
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

    private fun boostBothStreams(context: Context, utteranceId: String, targetPercent: Int) {
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            // Boost ALARM stream
            val aCur = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
            val aMax = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            val aTarget = ((aMax * targetPercent) / 100.0).toInt().coerceIn(1, aMax)
            if (aCur < aTarget) {
                previousAlarmVolumes[utteranceId] = aCur
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, aTarget, 0)
            }
            // Also boost MUSIC stream for OEM TTS engines that route internally via media
            val mCur = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
            val mMax = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val mTarget = ((mMax * targetPercent) / 100.0).toInt().coerceIn(1, mMax)
            if (mCur < mTarget) {
                previousMusicVolumes[utteranceId] = mCur
                audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, mTarget, 0)
            }
        } catch (_: Exception) {
        }
    }

    private fun restoreVolumesIfNeeded(utteranceId: String) {
        val ctx = appContext ?: return
        try {
            val audioManager = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            previousAlarmVolumes.remove(utteranceId)?.let {
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, it, 0)
            }
            previousMusicVolumes.remove(utteranceId)?.let {
                audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, it, 0)
            }
        } catch (_: Exception) {
        }
    }

    private fun playPaymentChime() {
        try {
            val toneGen = ToneGenerator(AudioManager.STREAM_ALARM, 100)
            toneGen.startTone(ToneGenerator.TONE_PROP_ACK, 160)
            mainHandler.postDelayed({
                try {
                    toneGen.release()
                } catch (_: Exception) {
                }
            }, 280L)
        } catch (_: Exception) {
        }
    }

    fun stop() {
        releasePlayer()
        try {
            tts?.stop()
        } catch (_: Exception) {
        }
        releaseWakeLock()
    }
}
