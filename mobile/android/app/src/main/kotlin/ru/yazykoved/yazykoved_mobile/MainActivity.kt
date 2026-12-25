package ru.yazykoved.yazykoved_mobile

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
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
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.atomic.AtomicBoolean
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity() {
    companion object {
        private const val TTS_CHANNEL_NAME = "yazykoved/mlkit_genai_tts"
        private const val PERMISSIONS_CHANNEL_NAME = "yazykoved/permissions"
        private const val REQUEST_RECORD_AUDIO_CODE = 4401
        private const val DEFAULT_LOCALE = "en-US"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val synthesizerLock = Any()
    private val audioTrackLock = Any()

    private var ttsChannel: MethodChannel? = null
    private var permissionsChannel: MethodChannel? = null
    private var pendingRecordAudioResult: MethodChannel.Result? = null
    private var pendingRecordAudioStatusMode: Boolean = false
    private var synthesizer: SpeechSynthesizer? = null
    private var synthesizerLocale: String? = null
    private var activeSpeakJob: Job? = null
    private var activeAudioTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_CHANNEL_NAME)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkFeatureStatus" -> handleCheckFeatureStatus(call, result)
                "playPcmFloat" -> handlePlayPcmFloat(call, result)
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
    }

    override fun onDestroy() {
        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        scope.cancel()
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

    private fun handlePlayPcmFloat(call: MethodCall, result: MethodChannel.Result) {
        val samples = call.argument<FloatArray>("samples")
        val sampleRate = call.argument<Int>("sampleRate") ?: 22050
        if (samples == null || samples.isEmpty() || sampleRate <= 0) {
            postSuccess(result, false)
            return
        }
        stopAudioTrack()
        activeSpeakJob?.cancel()
        activeSpeakJob = null
        synchronized(synthesizerLock) {
            synthesizer?.let { client ->
                runCatching { client.stop() }
            }
        }

        val replied = AtomicBoolean(false)
        activeSpeakJob = scope.launch {
            var track: AudioTrack? = null
            try {
                val minBufferBytes = AudioTrack.getMinBufferSize(
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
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
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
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
                while (offset < samples.size && isActive) {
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
                if (isActive) {
                    runCatching { created.stop() }
                    val tailMs = ((bufferBytes / 4L) * 1000L / sampleRate.toLong()).coerceIn(20L, 400L)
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
            runCatching { track.release() }
        }
    }

    private fun handleStop(result: MethodChannel.Result) {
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
