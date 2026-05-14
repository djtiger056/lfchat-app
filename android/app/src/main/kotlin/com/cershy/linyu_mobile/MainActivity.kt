package com.cershy.linyu_mobile

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.media.audiofx.NoiseSuppressor
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    private val isRecording = AtomicBoolean(false)
    private var audioRecord: AudioRecord? = null
    private var audioTrack: AudioTrack? = null
    private var recordThread: Thread? = null
    private var recordEventSink: EventChannel.EventSink? = null
    private var echoCanceler: AcousticEchoCanceler? = null
    private var noiseSuppressor: NoiseSuppressor? = null

    private val audioManager: AudioManager by lazy {
        getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyPreferredHighRefreshRate()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "linyu_mobile/ai_call_audio"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startCapture" -> {
                    try {
                        val sampleRate = call.argument<Int>("sampleRate") ?: 16000
                        val channels = call.argument<Int>("channels") ?: 1
                        val frameMs = call.argument<Int>("frameMs") ?: 20
                        startCapture(sampleRate, channels, frameMs)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("AUDIO_CAPTURE_START_FAILED", e.message, null)
                    }
                }

                "stopCapture" -> {
                    stopCapture()
                    result.success(null)
                }

                "startPlayback" -> {
                    try {
                        val sampleRate = call.argument<Int>("sampleRate") ?: 16000
                        val channels = call.argument<Int>("channels") ?: 1
                        startPlayback(sampleRate, channels)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("AUDIO_PLAYBACK_START_FAILED", e.message, null)
                    }
                }

                "writePlaybackFrame" -> {
                    val bytes = call.arguments as? ByteArray
                    if (bytes == null) {
                        result.error("AUDIO_FRAME_INVALID", "empty frame", null)
                    } else {
                        writePlaybackFrame(bytes)
                        result.success(null)
                    }
                }

                "stopPlayback" -> {
                    stopPlayback()
                    result.success(null)
                }

                "setSpeakerOn" -> {
                    val enabled = call.argument<Boolean>("enabled") == true
                    setSpeakerOn(enabled)
                    result.success(null)
                }

                "getDeviceId" -> {
                    result.success(
                        Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: ""
                    )
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "linyu_mobile/ai_call_audio_record"
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                recordEventSink = events
            }

            override fun onCancel(arguments: Any?) {
                recordEventSink = null
            }
        })
    }

    private fun applyPreferredHighRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return
        }

        val activeDisplay = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display
        } else {
            windowManager.defaultDisplay
        } ?: return

        val currentMode = activeDisplay.mode
        val targetMode = activeDisplay.supportedModes
            .filter {
                it.physicalWidth == currentMode.physicalWidth &&
                    it.physicalHeight == currentMode.physicalHeight
            }
            .maxByOrNull { it.refreshRate } ?: return

        if (targetMode.refreshRate < 120f) {
            return
        }

        val attributes = window.attributes
        if (attributes.preferredDisplayModeId != targetMode.modeId) {
            attributes.preferredDisplayModeId = targetMode.modeId
            window.attributes = attributes
        }
    }

    private fun startCapture(sampleRate: Int, channels: Int, frameMs: Int) {
        stopCapture()
        val channelConfig =
            if (channels == 1) AudioFormat.CHANNEL_IN_MONO else AudioFormat.CHANNEL_IN_STEREO
        val minBufferSize = AudioRecord.getMinBufferSize(
            sampleRate,
            channelConfig,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBufferSize <= 0) {
            throw IllegalStateException("minBufferSize invalid: $minBufferSize")
        }
        val frameBytes = (sampleRate * channels * 2 * frameMs) / 1000
        val bufferSize = maxOf(minBufferSize, frameBytes * 2)
        val record = AudioRecord(
            MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            sampleRate,
            channelConfig,
            AudioFormat.ENCODING_PCM_16BIT,
            bufferSize
        )
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            throw IllegalStateException("AudioRecord initialize failed")
        }

        audioRecord = record
        setupAudioEffects(record.audioSessionId)
        audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
        record.startRecording()
        isRecording.set(true)

        recordThread = Thread {
            val readBuffer = ByteArray(bufferSize)
            val frameBuffer = ByteArray(frameBytes)
            var frameOffset = 0
            while (isRecording.get()) {
                val read = try {
                    record.read(readBuffer, 0, readBuffer.size)
                } catch (_: Exception) {
                    -1
                }
                if (read <= 0) continue

                var srcOffset = 0
                while (srcOffset < read) {
                    val copy = minOf(frameBytes - frameOffset, read - srcOffset)
                    System.arraycopy(readBuffer, srcOffset, frameBuffer, frameOffset, copy)
                    frameOffset += copy
                    srcOffset += copy
                    if (frameOffset >= frameBytes) {
                        val out = frameBuffer.copyOf()
                        runOnUiThread {
                            recordEventSink?.success(out)
                        }
                        frameOffset = 0
                    }
                }
            }
        }.also {
            it.name = "AiCallRecordThread"
            it.start()
        }
    }

    private fun stopCapture() {
        isRecording.set(false)
        val thread = recordThread
        recordThread = null
        try {
            thread?.join(200)
        } catch (_: InterruptedException) {
        }

        val record = audioRecord
        audioRecord = null
        try {
            record?.stop()
        } catch (_: Exception) {
        }
        record?.release()
        releaseAudioEffects()
        if (audioTrack == null) {
            audioManager.mode = AudioManager.MODE_NORMAL
        }
    }

    private fun startPlayback(sampleRate: Int, channels: Int) {
        stopPlayback()
        val channelConfig =
            if (channels == 1) AudioFormat.CHANNEL_OUT_MONO else AudioFormat.CHANNEL_OUT_STEREO
        val minBufferSize = AudioTrack.getMinBufferSize(
            sampleRate,
            channelConfig,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBufferSize <= 0) {
            throw IllegalStateException("playback minBufferSize invalid: $minBufferSize")
        }
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val format = AudioFormat.Builder()
            .setSampleRate(sampleRate)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setChannelMask(channelConfig)
            .build()
        val bufferSize = maxOf(minBufferSize, sampleRate * channels * 2 / 10)
        val track = AudioTrack(
            attributes,
            format,
            bufferSize,
            AudioTrack.MODE_STREAM,
            AudioManager.AUDIO_SESSION_ID_GENERATE
        )
        if (track.state != AudioTrack.STATE_INITIALIZED) {
            track.release()
            throw IllegalStateException("AudioTrack initialize failed")
        }
        audioTrack = track
        audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
        track.play()
    }

    private fun writePlaybackFrame(bytes: ByteArray) {
        val track = audioTrack ?: return
        if (bytes.isEmpty()) return
        var offset = 0
        while (offset < bytes.size) {
            val written = try {
                track.write(bytes, offset, bytes.size - offset)
            } catch (_: Exception) {
                break
            }
            if (written <= 0) break
            offset += written
        }
    }

    private fun stopPlayback() {
        val track = audioTrack
        audioTrack = null
        try {
            track?.pause()
            track?.flush()
            track?.stop()
        } catch (_: Exception) {
        }
        track?.release()
        if (audioRecord == null) {
            audioManager.mode = AudioManager.MODE_NORMAL
            audioManager.isSpeakerphoneOn = false
        }
    }

    private fun setSpeakerOn(enabled: Boolean) {
        audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
        audioManager.isSpeakerphoneOn = enabled
    }

    private fun setupAudioEffects(audioSessionId: Int) {
        releaseAudioEffects()
        if (AcousticEchoCanceler.isAvailable()) {
            echoCanceler = AcousticEchoCanceler.create(audioSessionId)?.apply {
                enabled = true
            }
        }
        if (NoiseSuppressor.isAvailable()) {
            noiseSuppressor = NoiseSuppressor.create(audioSessionId)?.apply {
                enabled = true
            }
        }
    }

    private fun releaseAudioEffects() {
        try {
            echoCanceler?.release()
        } catch (_: Exception) {
        }
        echoCanceler = null
        try {
            noiseSuppressor?.release()
        } catch (_: Exception) {
        }
        noiseSuppressor = null
    }

    override fun onDestroy() {
        stopCapture()
        stopPlayback()
        super.onDestroy()
    }
}
