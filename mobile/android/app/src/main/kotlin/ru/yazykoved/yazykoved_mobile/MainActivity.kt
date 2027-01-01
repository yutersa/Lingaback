package ru.yazykoved.yazykoved_mobile

import android.Manifest
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.system.Os
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.texttospeech.SpeechSynthesis
import com.google.mlkit.genai.texttospeech.SpeechSynthesizer
import com.google.mlkit.genai.texttospeech.SpeechSynthesizerOptions
import com.google.mlkit.genai.texttospeech.SpeechSynthesizerRequest
import com.google.mlkit.genai.texttospeech.SpeechSynthesizerResponse
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.cancel
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    companion object {
        private const val TTS_CHANNEL_NAME = "yazykoved/mlkit_genai_tts"
        private const val PERMISSIONS_CHANNEL_NAME = "yazykoved/permissions"
        private const val HAPTICS_CHANNEL_NAME = "yazykoved/haptics"
        private const val PLATFORM_BRIDGE_CHANNEL_NAME = "yazykoved/platform_bridge"
        private const val REQUEST_RECORD_AUDIO_CODE = 4401
        private const val DEFAULT_LOCALE = "en-US"
        private const val PHONON_SAMPLE_RATE = 24000
        private const val PHONON_IDLE_UNLOAD_MS = 180_000L

        const val PLATFORM_PREFS_NAME = "yazykoved_platform_bridge"
        const val KEY_PENDING_CAPTURED_WORDS = "pending_captured_words"
        const val KEY_WIDGET_CEFR_LEVEL = "widget_cefr_level"
        const val KEY_WIDGET_CURRENT_STREAK = "widget_current_streak"
        const val KEY_WIDGET_DAILY_XP_EARNED = "widget_daily_xp_earned"
        const val KEY_WIDGET_DAILY_GOAL_XP = "widget_daily_goal_xp"
        const val KEY_WIDGET_DUE_VOCAB_COUNT = "widget_due_vocab_count"
        const val KEY_WIDGET_LOCALE_CODE = "widget_locale_code"
        const val EXTRA_MINI_READER_TEXT = "ru.yazykoved.extra.MINI_READER_TEXT"
        const val EXTRA_TARGET_ROUTE = "ru.yazykoved.extra.TARGET_ROUTE"
        const val ACTION_OPEN_MINI_READER = "ru.yazykoved.action.OPEN_MINI_READER"
        const val ACTION_OPEN_ROUTE = "ru.yazykoved.action.OPEN_ROUTE"

        private val capturedWordsLock = Any()

        fun appendCapturedWord(
            context: Context,
            id: String,
            word: String,
            translation: String,
            contextSentence: String?,
        ) {
            synchronized(capturedWordsLock) {
                val prefs = context.applicationContext.getSharedPreferences(
                    PLATFORM_PREFS_NAME,
                    Context.MODE_PRIVATE,
                )
                val existingRaw = prefs.getString(KEY_PENDING_CAPTURED_WORDS, null)
                val array = if (existingRaw.isNullOrBlank()) {
                    JSONArray()
                } else {
                    runCatching { JSONArray(existingRaw) }.getOrElse { JSONArray() }
                }
                val item = JSONObject().apply {
                    put("id", id)
                    put("word", word)
                    put("translation", translation)
                    if (!contextSentence.isNullOrBlank()) {
                        put("contextSentence", contextSentence)
                    } else {
                        put("contextSentence", JSONObject.NULL)
                    }
                }
                array.put(item)
                prefs.edit().putString(KEY_PENDING_CAPTURED_WORDS, array.toString()).commit()
            }
        }

        fun drainCapturedWords(context: Context): List<Map<String, Any?>> {
            val raw = synchronized(capturedWordsLock) {
                val prefs = context.applicationContext.getSharedPreferences(
                    PLATFORM_PREFS_NAME,
                    Context.MODE_PRIVATE,
                )
                val stored = prefs.getString(KEY_PENDING_CAPTURED_WORDS, null)
                prefs.edit().remove(KEY_PENDING_CAPTURED_WORDS).commit()
                stored
            }
            if (raw.isNullOrBlank()) {
                return emptyList()
            }
            val array = runCatching { JSONArray(raw) }.getOrNull() ?: return emptyList()
            val results = ArrayList<Map<String, Any?>>(array.length())
            for (index in 0 until array.length()) {
                val obj = array.optJSONObject(index) ?: continue
                val id = obj.optString("id", "").trim()
                val word = obj.optString("word", "").trim()
                val translation = obj.optString("translation", "").trim()
                if (id.isEmpty() || word.isEmpty() || translation.isEmpty()) {
                    continue
                }
                val contextSentence = if (obj.isNull("contextSentence")) {
                    null
                } else {
                    obj.optString("contextSentence", "").trim().ifEmpty { null }
                }
                results.add(
                    mapOf(
                        "id" to id,
                        "word" to word,
                        "translation" to translation,
                        "contextSentence" to contextSentence,
                    ),
                )
            }
            return results
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val phononExecutor = Executors.newSingleThreadExecutor()
    private val phononDispatcher = phononExecutor.asCoroutineDispatcher()
    private val synthesizerLock = Any()
    private val audioTrackLock = Any()
    private val phononLock = Any()
    private val phononGeneration = AtomicLong(0)

    private var ttsChannel: MethodChannel? = null
    private var permissionsChannel: MethodChannel? = null
    private var hapticsChannel: MethodChannel? = null
    private var platformBridgeChannel: MethodChannel? = null
    private var pendingExternalAction: Map<String, String>? = null
    private var pendingRecordAudioResult: MethodChannel.Result? = null
    private var pendingRecordAudioStatusMode: Boolean = false
    private var synthesizer: SpeechSynthesizer? = null
    private var synthesizerLocale: String? = null
    private var phononTts: PhononTTS? = null
    private var phononModelDir: String? = null
    private var phononLang: String? = null
    private var phononEnvConfigured: Boolean = false
    private var activeSpeakJob: Job? = null
    private var phononIdleUnloadJob: Job? = null
    private var activeAudioTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_CHANNEL_NAME)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkFeatureStatus" -> handleCheckFeatureStatus(call, result)
                "playPcmFloat" -> handlePlayPcmFloat(call, result)
                "playWavBoosted" -> handlePlayWavBoosted(call, result)
                "speakPhonon" -> handleSpeakPhonon(call, result)
                "disposePhonon" -> handleDisposePhonon(result)
                "speak" -> handleSpeak(call, result)
                "stop" -> handleStop(result)
                else -> result.notImplemented()
            }
        }
        ttsChannel = channel

        val permChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PERMISSIONS_CHANNEL_NAME,
        )
        permChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "ensureRecordAudio" -> handleEnsureRecordAudio(result, statusMode = false)
                "requestRecordAudioStatus" -> handleEnsureRecordAudio(result, statusMode = true)
                "openAppSettings" -> handleOpenAppSettings(result)
                "getTimeZoneId" -> result.success(TimeZone.getDefault().id)
                else -> result.notImplemented()
            }
        }
        permissionsChannel = permChannel

        val vibChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HAPTICS_CHANNEL_NAME,
        )
        vibChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "trigger" -> {
                    val type = call.argument<String>("type").orEmpty()
                    handleTriggerHaptic(type)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        hapticsChannel = vibChannel

        if (pendingExternalAction == null) {
            pendingExternalAction = extractExternalAction(intent)
            if (pendingExternalAction != null) {
                clearExternalActionExtras(intent)
            }
        }

        val bridgeChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PLATFORM_BRIDGE_CHANNEL_NAME,
        )
        bridgeChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeInitialAction" -> {
                    val action = pendingExternalAction ?: extractExternalAction(intent)?.also {
                        clearExternalActionExtras(intent)
                    }
                    pendingExternalAction = null
                    result.success(action)
                }
                "drainCapturedWords" -> result.success(drainCapturedWords(this))
                "updateHomeWidget" -> handleUpdateHomeWidget(call, result)
                "requestPinHomeWidget" -> result.success(YazykovedHomeWidgetProvider.requestPin(this))
                "shareTextFile" -> handleShareTextFile(call, result)
                else -> result.notImplemented()
            }
        }
        platformBridgeChannel = bridgeChannel
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = extractExternalAction(intent) ?: return
        clearExternalActionExtras(intent)
        val channel = platformBridgeChannel
        if (channel != null) {
            mainHandler.post {
                channel.invokeMethod(
                    "onExternalAction",
                    action,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) = Unit

                        override fun error(
                            errorCode: String,
                            errorMessage: String?,
                            errorDetails: Any?,
                        ) {
                            pendingExternalAction = action
                        }

                        override fun notImplemented() {
                            pendingExternalAction = action
                        }
                    },
                )
            }
        } else {
            pendingExternalAction = action
        }
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN && activeSpeakJob?.isActive != true) {
            val expectedGeneration = phononGeneration.get()
            enqueuePhononUnload(expectedGeneration)
        }
    }

    override fun onDestroy() {
        phononGeneration.incrementAndGet()
        stopAudioTrack()
        phononIdleUnloadJob?.cancel()
        phononIdleUnloadJob = null
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        scope.cancel()
        runCatching {
            phononExecutor.execute {
                synchronized(phononLock) {
                    runCatching { phononTts?.close() }
                    phononTts = null
                    phononModelDir = null
                    phononLang = null
                }
            }
        }
        phononExecutor.shutdown()
        synchronized(synthesizerLock) {
            synthesizer?.let { client ->
                runCatching { client.stop() }
                runCatching { client.close() }
            }
            synthesizer = null
            synthesizerLocale = null
        }
        val pending = pendingRecordAudioResult
        val statusMode = pendingRecordAudioStatusMode
        pendingRecordAudioResult = null
        pendingRecordAudioStatusMode = false
        if (pending != null) {
            runCatching {
                pending.success(if (statusMode) "denied" else false)
            }
        }
        ttsChannel?.setMethodCallHandler(null)
        ttsChannel = null
        permissionsChannel?.setMethodCallHandler(null)
        permissionsChannel = null
        hapticsChannel?.setMethodCallHandler(null)
        hapticsChannel = null
        platformBridgeChannel?.setMethodCallHandler(null)
        platformBridgeChannel = null
        super.onDestroy()
    }

    private fun handleEnsureRecordAudio(result: MethodChannel.Result, statusMode: Boolean) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(if (statusMode) "granted" else true)
            return
        }
        if (pendingRecordAudioResult != null) {
            result.success(if (statusMode) "denied" else false)
            return
        }
        pendingRecordAudioResult = result
        pendingRecordAudioStatusMode = statusMode
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            REQUEST_RECORD_AUDIO_CODE,
        )
    }

    private fun handleOpenAppSettings(result: MethodChannel.Result) {
        val opened = runCatching {
            val intent = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", packageName, null),
            )
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        }.getOrDefault(false)
        result.success(opened)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_RECORD_AUDIO_CODE) {
            val pending = pendingRecordAudioResult
            val statusMode = pendingRecordAudioStatusMode
            pendingRecordAudioResult = null
            pendingRecordAudioStatusMode = false
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (statusMode) {
                val status = when {
                    granted -> "granted"
                    !ActivityCompat.shouldShowRequestPermissionRationale(
                        this,
                        Manifest.permission.RECORD_AUDIO,
                    ) -> "permanently_denied"
                    else -> "denied"
                }
                pending?.success(status)
            } else {
                pending?.success(granted)
            }
        }
    }

    private fun handleCheckFeatureStatus(call: MethodCall, result: MethodChannel.Result) {
        val localeTag = call.argument<String>("locale") ?: DEFAULT_LOCALE
        scope.launch {
            val available = try {
                val locale = Locale.forLanguageTag(localeTag)
                val client = getOrCreateSynthesizer(localeTag, locale)
                val voice = client.getSupportedVoices(locale).firstOrNull()
                if (voice == null) {
                    false
                } else {
                    val status = client.checkStatus(voice)
                    status == FeatureStatus.AVAILABLE || status == FeatureStatus.DOWNLOADABLE
                }
            } catch (_: Throwable) {
                false
            }
            postSuccess(result, available)
        }
    }

    private fun handleSpeak(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text")?.trim().orEmpty()
        if (text.isEmpty()) {
            postSuccess(result, null)
            return
        }
        val rate = call.argument<Double>("rate") ?: 1.0
        if (kotlin.math.abs(rate - 1.0) > 0.15) {
            result.error("UNSUPPORTED_RATE", "ML Kit GenAI TTS only supports 1.0 rate", null)
            return
        }
        val localeTag = call.argument<String>("locale") ?: DEFAULT_LOCALE
        val replied = AtomicBoolean(false)

        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = scope.launch {
            try {
                val locale = Locale.forLanguageTag(localeTag)
                val client = getOrCreateSynthesizer(localeTag, locale)
                val voice = client.getSupportedVoices(locale).firstOrNull()
                if (voice == null) {
                    postErrorOnce(
                        replied,
                        result,
                        "UNAVAILABLE",
                        "ML Kit GenAI TTS is unavailable on this device",
                    )
                    return@launch
                }
                var status = client.checkStatus(voice)
                if (status == FeatureStatus.DOWNLOADABLE) {
                    var downloadFailure: String? = null
                    client.download(voice).collect { downloadStatus ->
                        if (downloadStatus is DownloadStatus.DownloadFailed) {
                            downloadFailure = downloadStatus.e.message ?: "ML Kit GenAI TTS download failed"
                        }
                    }
                    if (downloadFailure != null) {
                        postErrorOnce(replied, result, "UNAVAILABLE", downloadFailure)
                        return@launch
                    }
                    status = client.checkStatus(voice)
                }
                if (status != FeatureStatus.AVAILABLE) {
                    postErrorOnce(
                        replied,
                        result,
                        "UNAVAILABLE",
                        "ML Kit GenAI TTS is unavailable on this device",
                    )
                    return@launch
                }

                val audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
                val request = SpeechSynthesizerRequest(
                    SpeechSynthesizerRequest.Input.Text(text, voice),
                    audioAttributes,
                    SpeechSynthesizerRequest.QueueMode.QUEUE_FLUSH,
                )

                client.synthesize(request).collect { response ->
                    when (response) {
                        is SpeechSynthesizerResponse.Error -> {
                            postErrorOnce(
                                replied,
                                result,
                                "TTS_SYNTHESIS_ERROR",
                                "ML Kit GenAI TTS failed with error code ${response.errorCode}",
                            )
                        }
                        is SpeechSynthesizerResponse.StatusUpdate -> {
                            if (
                                response.status == SpeechSynthesizerResponse.Status.DONE ||
                                response.status == SpeechSynthesizerResponse.Status.STOP
                            ) {
                                postSuccessOnce(replied, result, null)
                            }
                        }
                        else -> Unit
                    }
                }
                postSuccessOnce(replied, result, null)
            } catch (_: CancellationException) {
                postSuccessOnce(replied, result, null)
            } catch (t: Throwable) {
                postErrorOnce(
                    replied,
                    result,
                    "TTS_ERROR",
                    t.message ?: "ML Kit GenAI TTS synthesis failed",
                )
            }
        }
    }

    private class DecodedWav(
        val samples: FloatArray,
        val sampleRate: Int,
        val channelCount: Int,
    )

    private fun handlePlayPcmFloat(call: MethodCall, result: MethodChannel.Result) {
        val samples = call.argument<FloatArray>("samples")
        val sampleRate = call.argument<Int>("sampleRate") ?: 22050
        if (samples == null || samples.isEmpty() || sampleRate <= 0) {
            postSuccess(result, false)
            return
        }
        playPcmBuffer(samples, sampleRate, channelCount = 1, result = result)
    }

    private fun handlePlayWavBoosted(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")?.trim().orEmpty()
        val gain = (call.argument<Double>("gain") ?: 1.35).toFloat().coerceIn(0.5f, 2.0f)
        if (path.isEmpty()) {
            postSuccess(result, false)
            return
        }
        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = scope.launch {
            val decoded = runCatching { decodeWavBoosted(File(path), gain) }.getOrNull()
            if (!isActive) {
                postSuccess(result, true)
                return@launch
            }
            if (decoded == null || decoded.samples.isEmpty() || decoded.sampleRate <= 0) {
                postSuccess(result, false)
                return@launch
            }
            streamPcmBuffer(decoded.samples, decoded.sampleRate, decoded.channelCount, result)
        }
    }

    private fun decodeWavBoosted(file: File, gain: Float): DecodedWav? {
        if (!file.isFile) {
            return null
        }
        val bytes = file.readBytes()
        if (bytes.size < 44) {
            return null
        }
        if (
            bytes[0] != 'R'.code.toByte() ||
            bytes[1] != 'I'.code.toByte() ||
            bytes[2] != 'F'.code.toByte() ||
            bytes[3] != 'F'.code.toByte() ||
            bytes[8] != 'W'.code.toByte() ||
            bytes[9] != 'A'.code.toByte() ||
            bytes[10] != 'V'.code.toByte() ||
            bytes[11] != 'E'.code.toByte()
        ) {
            return null
        }
        val buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        var offset = 12
        var audioFormat = 0
        var numChannels = 0
        var sampleRate = 0
        var bitsPerSample = 0
        var dataStart = -1
        var dataSize = 0
        while (offset + 8 <= bytes.size) {
            val id = String(bytes, offset, 4, Charsets.US_ASCII)
            val chunkSize = buffer.getInt(offset + 4)
            if (chunkSize < 0) {
                break
            }
            val chunkDataStart = offset + 8
            if (chunkDataStart + chunkSize > bytes.size) {
                if (id == "data" && audioFormat > 0) {
                    dataStart = chunkDataStart
                    dataSize = bytes.size - chunkDataStart
                }
                break
            }
            when (id) {
                "fmt " -> if (chunkSize >= 16) {
                    audioFormat = buffer.getShort(chunkDataStart).toInt() and 0xFFFF
                    numChannels = buffer.getShort(chunkDataStart + 2).toInt() and 0xFFFF
                    sampleRate = buffer.getInt(chunkDataStart + 4)
                    bitsPerSample = buffer.getShort(chunkDataStart + 14).toInt() and 0xFFFF
                }
                "data" -> {
                    dataStart = chunkDataStart
                    dataSize = chunkSize
                }
            }
            val alignedSize = if (chunkSize % 2 == 1) chunkSize + 1 else chunkSize
            offset = chunkDataStart + alignedSize
        }
        if (
            dataStart < 0 ||
            dataSize <= 0 ||
            sampleRate <= 0 ||
            (numChannels != 1 && numChannels != 2)
        ) {
            return null
        }
        val samples = when {
            audioFormat == 1 && bitsPerSample == 16 -> {
                val count = dataSize / 2
                FloatArray(count) { i ->
                    val raw = buffer.getShort(dataStart + i * 2).toFloat() / 32768.0f
                    applySoftBoost(raw, gain)
                }
            }
            audioFormat == 1 && bitsPerSample == 8 -> {
                FloatArray(dataSize) { i ->
                    val raw = ((bytes[dataStart + i].toInt() and 0xFF) - 128) / 128.0f
                    applySoftBoost(raw, gain)
                }
            }
            audioFormat == 3 && bitsPerSample == 32 -> {
                val count = dataSize / 4
                FloatArray(count) { i ->
                    val raw = buffer.getFloat(dataStart + i * 4)
                    if (raw.isFinite()) applySoftBoost(raw, gain) else 0f
                }
            }
            else -> return null
        }
        return DecodedWav(samples, sampleRate, numChannels)
    }

    private fun applySoftBoost(sample: Float, gain: Float): Float {
        val boosted = sample * gain
        val absVal = kotlin.math.abs(boosted)
        val knee = 0.88f
        if (absVal <= knee) {
            return boosted
        }
        val headroom = 0.99f - knee
        val compressed = knee + headroom * kotlin.math.tanh(((absVal - knee) / headroom).toDouble()).toFloat()
        return if (boosted >= 0f) compressed else -compressed
    }

    private fun playPcmBuffer(
        samples: FloatArray,
        sampleRate: Int,
        channelCount: Int,
        result: MethodChannel.Result,
    ) {
        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        synchronized(synthesizerLock) {
            synthesizer?.let { client ->
                runCatching { client.stop() }
            }
        }

        activeSpeakJob = scope.launch {
            streamPcmBuffer(samples, sampleRate, channelCount, result)
        }
    }

    private suspend fun streamPcmBuffer(
        samples: FloatArray,
        sampleRate: Int,
        channelCount: Int,
        result: MethodChannel.Result,
    ) {
        val replied = AtomicBoolean(false)
        val channelMask = if (channelCount == 2) {
            AudioFormat.CHANNEL_OUT_STEREO
        } else {
            AudioFormat.CHANNEL_OUT_MONO
        }
        var track: AudioTrack? = null
        try {
            val minBufferBytes = AudioTrack.getMinBufferSize(
                sampleRate,
                channelMask,
                AudioFormat.ENCODING_PCM_FLOAT,
            )
            val bufferBytes = maxOf(minBufferBytes, 4096)
            val created = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(channelMask)
                        .build(),
                )
                .setTransferMode(AudioTrack.MODE_STREAM)
                .setBufferSizeInBytes(bufferBytes)
                .build()
            track = created
            synchronized(audioTrackLock) {
                activeAudioTrack = created
            }
            created.play()

            val chunkSize = 1024
            var offset = 0
            while (offset < samples.size && kotlinx.coroutines.currentCoroutineContext().isActive) {
                val count = minOf(chunkSize, samples.size - offset)
                val written = created.write(
                    samples,
                    offset,
                    count,
                    AudioTrack.WRITE_BLOCKING,
                )
                if (written <= 0) {
                    break
                }
                offset += written
            }
            if (kotlinx.coroutines.currentCoroutineContext().isActive) {
                runCatching { created.stop() }
                val bytesPerFrame = 4L * channelCount.toLong()
                val tailMs = ((bufferBytes / bytesPerFrame) * 1000L / sampleRate.toLong()).coerceIn(20L, 400L)
                kotlinx.coroutines.delay(tailMs)
            }
            postSuccessOnce(replied, result, true)
        } catch (_: CancellationException) {
            postSuccessOnce(replied, result, true)
        } catch (t: Throwable) {
            postErrorOnce(
                replied,
                result,
                "AUDIO_TRACK_ERROR",
                t.message ?: "AudioTrack playback failed",
            )
        } finally {
            val toRelease = track
            if (toRelease != null) {
                synchronized(audioTrackLock) {
                    if (activeAudioTrack === toRelease) {
                        activeAudioTrack = null
                    }
                }
                runCatching { toRelease.pause() }
                runCatching { toRelease.flush() }
                runCatching { toRelease.release() }
            }
        }
    }

    private fun stopAudioTrack() {
        val track: AudioTrack?
        synchronized(audioTrackLock) {
            track = activeAudioTrack
            activeAudioTrack = null
        }
        if (track != null) {
            runCatching { track.pause() }
            runCatching { track.flush() }
            runCatching { track.stop() }
        }
    }

    private fun handleSpeakPhonon(call: MethodCall, result: MethodChannel.Result) {
        val modelDir = call.argument<String>("modelDir")?.trim().orEmpty()
        val text = call.argument<String>("text")?.trim().orEmpty()
        val lang = call.argument<String>("lang")?.trim().takeUnless { it.isNullOrEmpty() } ?: "en"
        val rate = (call.argument<Double>("rate") ?: 1.0).coerceIn(0.5, 1.5)
        val gain = (call.argument<Double>("gain") ?: 1.15).toFloat().coerceIn(0.5f, 2.0f)
        if (modelDir.isEmpty() || text.isEmpty()) {
            postSuccess(result, false)
            return
        }
        val myGeneration = phononGeneration.incrementAndGet()
        phononIdleUnloadJob?.cancel()
        phononIdleUnloadJob = null
        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        synchronized(synthesizerLock) {
            synthesizer?.let { client ->
                runCatching { client.stop() }
            }
        }
        val replied = AtomicBoolean(false)
        activeSpeakJob = scope.launch(phononDispatcher) {
            var track: AudioTrack? = null
            try {
                val tts = getOrCreatePhonon(modelDir, lang)
                if (phononGeneration.get() != myGeneration || !currentCoroutineContext().isActive) {
                    postSuccessOnce(replied, result, true)
                    return@launch
                }
                val minBufferBytes = AudioTrack.getMinBufferSize(
                    PHONON_SAMPLE_RATE,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_FLOAT,
                )
                val bufferBytes = maxOf(minBufferBytes, 8192)
                val created = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build(),
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
                            .setSampleRate(PHONON_SAMPLE_RATE)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build(),
                    )
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .setBufferSizeInBytes(bufferBytes)
                    .build()
                track = created
                if (kotlin.math.abs(rate - 1.0) > 0.05) {
                    runCatching {
                        created.playbackParams = created.playbackParams
                            .setSpeed(rate.toFloat())
                            .setPitch(1.0f)
                    }
                }
                if (phononGeneration.get() != myGeneration || !currentCoroutineContext().isActive) {
                    postSuccessOnce(replied, result, true)
                    return@launch
                }
                synchronized(audioTrackLock) {
                    activeAudioTrack = created
                }
                created.play()

                val isJobActive = currentCoroutineContext().isActive
                synchronized(phononLock) {
                    if (
                        phononTts !== tts ||
                        phononGeneration.get() != myGeneration ||
                        !isJobActive
                    ) {
                        postSuccessOnce(replied, result, true)
                        return@launch
                    }
                    tts.speak(text) { pcm ->
                        if (phononGeneration.get() != myGeneration || pcm.isEmpty()) {
                            return@speak false
                        }
                        if (kotlin.math.abs(gain - 1.0f) > 0.01f) {
                            for (i in pcm.indices) {
                                pcm[i] = applySoftBoost(pcm[i], gain)
                            }
                        }
                        val written = runCatching {
                            created.write(pcm, 0, pcm.size, AudioTrack.WRITE_BLOCKING)
                        }.getOrDefault(-1)
                        written > 0 && phononGeneration.get() == myGeneration
                    }
                }
                if (phononGeneration.get() == myGeneration && currentCoroutineContext().isActive) {
                    runCatching { created.stop() }
                    val tailMs = ((bufferBytes / 4L) * 1000L / (PHONON_SAMPLE_RATE.toDouble() * rate))
                        .toLong()
                        .coerceIn(30L, 500L)
                    delay(tailMs)
                }
                postSuccessOnce(replied, result, true)
            } catch (_: CancellationException) {
                postSuccessOnce(replied, result, true)
            } catch (t: Throwable) {
                postErrorOnce(
                    replied,
                    result,
                    "PHONON_ERROR",
                    t.message ?: "Phonon synthesis failed",
                )
            } finally {
                val toRelease = track
                if (toRelease != null) {
                    synchronized(audioTrackLock) {
                        if (activeAudioTrack === toRelease) {
                            activeAudioTrack = null
                        }
                    }
                    runCatching { toRelease.pause() }
                    runCatching { toRelease.flush() }
                    runCatching { toRelease.release() }
                }
                if (phononGeneration.get() == myGeneration) {
                    mainHandler.post {
                        if (phononGeneration.get() == myGeneration) {
                            schedulePhononIdleUnload(myGeneration)
                        }
                    }
                }
            }
        }
    }

    private fun schedulePhononIdleUnload(expectedGeneration: Long) {
        phononIdleUnloadJob?.cancel()
        phononIdleUnloadJob = scope.launch {
            delay(PHONON_IDLE_UNLOAD_MS)
            if (phononGeneration.get() == expectedGeneration && activeSpeakJob?.isActive != true) {
                enqueuePhononUnload(expectedGeneration)
            }
        }
    }

    private fun enqueuePhononUnload(expectedGeneration: Long) {
        scope.launch(phononDispatcher) {
            synchronized(phononLock) {
                if (phononGeneration.get() != expectedGeneration || activeSpeakJob?.isActive == true) {
                    return@launch
                }
                runCatching { phononTts?.close() }
                phononTts = null
                phononModelDir = null
                phononLang = null
            }
        }
    }

    private fun handleDisposePhonon(result: MethodChannel.Result) {
        phononGeneration.incrementAndGet()
        stopAudioTrack()
        phononIdleUnloadJob?.cancel()
        phononIdleUnloadJob = null
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        scope.launch(phononDispatcher) {
            synchronized(phononLock) {
                runCatching { phononTts?.close() }
                phononTts = null
                phononModelDir = null
                phononLang = null
            }
            postSuccess(result, null)
        }
    }

    private fun getOrCreatePhonon(modelDir: String, lang: String): PhononTTS {
        synchronized(phononLock) {
            if (!phononEnvConfigured) {
                runCatching { Os.setenv("RAYON_NUM_THREADS", "2", true) }
                phononEnvConfigured = true
            }
            val existing = phononTts
            if (existing != null && phononModelDir == modelDir) {
                if (phononLang != lang) {
                    existing.setLanguage(lang)
                    phononLang = lang
                }
                return existing
            }
            runCatching { existing?.close() }
            val created = PhononTTS(modelDir, lang)
            val availableVoices = runCatching { created.voices }.getOrDefault(emptyList())
            if (availableVoices.isNotEmpty()) {
                val chosen = if (availableVoices.contains("default")) "default" else availableVoices.first()
                runCatching { created.setVoice(chosen) }
            }
            phononTts = created
            phononModelDir = modelDir
            phononLang = lang
            return created
        }
    }

    private fun handleTriggerHaptic(type: String) {
        val vibrator = resolveVibrator() ?: return
        if (!vibrator.hasVibrator()) {
            return
        }
        val effect = buildHapticEffect(vibrator, type) ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val attrs = VibrationAttributes.Builder()
                    .setUsage(VibrationAttributes.USAGE_TOUCH)
                    .build()
                vibrator.vibrate(effect, attrs)
            } else {
                vibrator.vibrate(effect)
            }
        }
    }

    private fun resolveVibrator(): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    private fun buildHapticEffect(vibrator: Vibrator, type: String): VibrationEffect? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val composed = tryComposePrimitives(vibrator, type)
            if (composed != null) {
                return composed
            }
        }
        val (timings, amplitudes) = when (type) {
            "selection" -> longArrayOf(0, 6) to intArrayOf(0, 185)
            "light_tap" -> longArrayOf(0, 8) to intArrayOf(0, 220)
            "medium_impact" -> longArrayOf(0, 11) to intArrayOf(0, 255)
            "toggle_on" -> longArrayOf(0, 9) to intArrayOf(0, 240)
            "toggle_off" -> longArrayOf(0, 6) to intArrayOf(0, 155)
            "success" -> longArrayOf(0, 7, 42, 11) to intArrayOf(0, 200, 0, 255)
            "error" -> longArrayOf(0, 13, 48, 16) to intArrayOf(0, 255, 0, 235)
            "celebration" -> longArrayOf(0, 7, 44, 9, 52, 13) to intArrayOf(0, 175, 0, 225, 0, 255)
            "warning" -> longArrayOf(0, 10, 62, 8) to intArrayOf(0, 235, 0, 180)
            else -> longArrayOf(0, 8) to intArrayOf(0, 200)
        }
        return if (vibrator.hasAmplitudeControl()) {
            VibrationEffect.createWaveform(timings, amplitudes, -1)
        } else {
            VibrationEffect.createWaveform(timings, -1)
        }
    }

    private fun tryComposePrimitives(vibrator: Vibrator, type: String): VibrationEffect? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return null
        }
        val isSOrAbove = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        val steps: List<Triple<Int, Float, Int>> = when (type) {
            "selection" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.72f, 0),
            )
            "light_tap" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.85f, 0),
            )
            "medium_impact" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 1.0f, 0),
            )
            "toggle_on" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.95f, 0),
            )
            "toggle_off" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.62f, 0),
            )
            "success" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.78f, 0),
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 1.0f, 46),
            )
            "error" -> if (isSOrAbove) {
                listOf(
                    Triple(VibrationEffect.Composition.PRIMITIVE_THUD, 1.0f, 0),
                    Triple(VibrationEffect.Composition.PRIMITIVE_THUD, 0.92f, 58),
                )
            } else {
                listOf(
                    Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 1.0f, 0),
                    Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.95f, 58),
                )
            }
            "celebration" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.65f, 0),
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.85f, 48),
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 1.0f, 56),
            )
            "warning" -> listOf(
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.92f, 0),
                Triple(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.70f, 68),
            )
            else -> return null
        }
        val ids = steps.map { it.first }.distinct().toIntArray()
        if (!vibrator.areAllPrimitivesSupported(*ids)) {
            return null
        }
        val composition = VibrationEffect.startComposition()
        for ((primitive, scale, delayMs) in steps) {
            composition.addPrimitive(primitive, scale, delayMs)
        }
        return composition.compose()
    }

    private fun handleStop(result: MethodChannel.Result) {
        phononGeneration.incrementAndGet()
        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        synchronized(synthesizerLock) {
            synthesizer?.let { client ->
                runCatching { client.stop() }
            }
        }
        postSuccess(result, null)
    }

    private fun getOrCreateSynthesizer(localeTag: String, locale: Locale): SpeechSynthesizer {
        synchronized(synthesizerLock) {
            val existing = synthesizer
            if (existing != null && synthesizerLocale == localeTag) {
                return existing
            }
            existing?.let { client ->
                runCatching { client.stop() }
                runCatching { client.close() }
            }
            val options = SpeechSynthesizerOptions.builder(locale)
                .setVoiceFallbackEnabled(false)
                .build()
            val created = SpeechSynthesis.getClient(options)
            synthesizer = created
            synthesizerLocale = localeTag
            return created
        }
    }

    private fun postSuccess(result: MethodChannel.Result, value: Any?) {
        mainHandler.post { result.success(value) }
    }

    private fun postSuccessOnce(
        replied: AtomicBoolean,
        result: MethodChannel.Result,
        value: Any?,
    ) {
        if (replied.compareAndSet(false, true)) {
            mainHandler.post { result.success(value) }
        }
    }

    private fun handleUpdateHomeWidget(call: MethodCall, result: MethodChannel.Result) {
        val cefrLevel = call.argument<String>("cefrLevel")
            ?.trim()
            ?.takeIf { it.isNotEmpty() }
            ?: "A1"
        val currentStreak = (call.argument<Number>("currentStreak")?.toInt() ?: 0).coerceAtLeast(0)
        val dailyXpEarned = (call.argument<Number>("dailyXpEarned")?.toInt() ?: 0).coerceAtLeast(0)
        val dailyGoalXp = (call.argument<Number>("dailyGoalXp")?.toInt() ?: 50).coerceAtLeast(1)
        val dueVocabCount = (call.argument<Number>("dueVocabCount")?.toInt() ?: 0).coerceAtLeast(0)
        val localeCode = call.argument<String>("localeCode")?.trim().orEmpty()

        getSharedPreferences(PLATFORM_PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_WIDGET_CEFR_LEVEL, cefrLevel)
            .putInt(KEY_WIDGET_CURRENT_STREAK, currentStreak)
            .putInt(KEY_WIDGET_DAILY_XP_EARNED, dailyXpEarned)
            .putInt(KEY_WIDGET_DAILY_GOAL_XP, dailyGoalXp)
            .putInt(KEY_WIDGET_DUE_VOCAB_COUNT, dueVocabCount)
            .putString(KEY_WIDGET_LOCALE_CODE, localeCode)
            .apply()

        YazykovedHomeWidgetProvider.updateAll(this)
        result.success(null)
    }

    private fun handleShareTextFile(call: MethodCall, result: MethodChannel.Result) {
        val rawName = call.argument<String>("fileName")?.trim().orEmpty()
        val safeName = rawName.replace(Regex("[^A-Za-z0-9._-]"), "_")
            .takeIf { it.isNotEmpty() && !it.startsWith(".") }
            ?: "yazykoved_export.txt"
        val mimeType = call.argument<String>("mimeType")?.trim()
            ?.takeIf { it.isNotEmpty() }
            ?: "text/plain"
        val content = call.argument<String>("content") ?: ""
        val subject = call.argument<String>("subject")?.trim().orEmpty()
        try {
            val exportsDir = File(cacheDir, "exports")
            if (!exportsDir.exists()) {
                exportsDir.mkdirs()
            }
            val outFile = File(exportsDir, safeName)
            outFile.writeText(content, Charsets.UTF_8)
            val authority = "${applicationContext.packageName}.fileprovider"
            val uri = FileProvider.getUriForFile(this, authority, outFile)
            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                if (subject.isNotEmpty()) {
                    putExtra(Intent.EXTRA_SUBJECT, subject)
                }
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(shareIntent, subject.ifEmpty { safeName })
            startActivity(chooser)
            result.success(true)
        } catch (_: Throwable) {
            result.success(false)
        }
    }

    private fun extractExternalAction(source: Intent?): Map<String, String>? {
        if (source == null) {
            return null
        }
        val miniReaderText = source.getStringExtra(EXTRA_MINI_READER_TEXT)?.trim().orEmpty()
        if (miniReaderText.isNotEmpty()) {
            return mapOf("type" to "mini_reader", "text" to miniReaderText)
        }
        val targetRoute = source.getStringExtra(EXTRA_TARGET_ROUTE)?.trim().orEmpty()
        if (targetRoute.isNotEmpty()) {
            return mapOf("type" to "route", "route" to targetRoute)
        }
        if (source.action == Intent.ACTION_SEND && source.type?.startsWith("text/") == true) {
            val sharedText = source.getCharSequenceExtra(Intent.EXTRA_TEXT)
                ?.toString()
                ?.trim()
                .orEmpty()
            if (sharedText.isNotEmpty()) {
                return mapOf("type" to "mini_reader", "text" to sharedText)
            }
        }
        return null
    }

    private fun clearExternalActionExtras(source: Intent?) {
        if (source == null) {
            return
        }
        source.removeExtra(EXTRA_MINI_READER_TEXT)
        source.removeExtra(EXTRA_TARGET_ROUTE)
        if (source.action == Intent.ACTION_SEND) {
            source.removeExtra(Intent.EXTRA_TEXT)
        }
    }

    private fun postErrorOnce(
        replied: AtomicBoolean,
        result: MethodChannel.Result,
        code: String,
        message: String,
    ) {
        if (replied.compareAndSet(false, true)) {
            mainHandler.post { result.error(code, message, null) }
        }
    }
}
