package dev.klik.klik

import android.view.KeyEvent
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.provider.MediaStore
import android.provider.Settings
import android.util.Log
import android.os.Handler
import android.os.Looper
import android.media.session.MediaSession
import android.media.session.PlaybackState
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sink: EventChannel.EventSink? = null
    private var connectionSink: EventChannel.EventSink? = null
    private var mediaSession: MediaSession? = null
    private lateinit var audioManager: AudioManager
    private val mediaActions = PlaybackState.ACTION_PLAY or
        PlaybackState.ACTION_PAUSE or
        PlaybackState.ACTION_PLAY_PAUSE or
        PlaybackState.ACTION_SKIP_TO_NEXT or
        PlaybackState.ACTION_SKIP_TO_PREVIOUS or
        PlaybackState.ACTION_STOP or
        PlaybackState.ACTION_FAST_FORWARD or
        PlaybackState.ACTION_REWIND

    private fun isMediaButton(keyCode: Int): Boolean = keyCode == KeyEvent.KEYCODE_HEADSETHOOK || keyCode in setOf(
        KeyEvent.KEYCODE_MEDIA_PLAY,
        KeyEvent.KEYCODE_MEDIA_PAUSE,
        KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
        KeyEvent.KEYCODE_MEDIA_NEXT,
        KeyEvent.KEYCODE_MEDIA_PREVIOUS,
        KeyEvent.KEYCODE_MEDIA_STOP,
        KeyEvent.KEYCODE_MEDIA_FAST_FORWARD,
        KeyEvent.KEYCODE_MEDIA_REWIND,
        KeyEvent.KEYCODE_MEDIA_RECORD,
        KeyEvent.KEYCODE_MEDIA_AUDIO_TRACK,
        KeyEvent.KEYCODE_MEDIA_CLOSE,
        KeyEvent.KEYCODE_MEDIA_EJECT,
        KeyEvent.KEYCODE_MEDIA_SKIP_FORWARD,
        KeyEvent.KEYCODE_MEDIA_SKIP_BACKWARD,
    )

    private fun earbudConnectionStatus(): Map<String, Any> {
        val bluetoothTypes = setOf(
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
            AudioDeviceInfo.TYPE_HEARING_AID,
            AudioDeviceInfo.TYPE_BLE_HEADSET,
        )
        val connected = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            .any { it.type in bluetoothTypes }
        return mapOf("connected" to connected)
    }

    private fun publishEarbudConnectionStatus() {
        if (::audioManager.isInitialized) connectionSink?.success(earbudConnectionStatus())
    }

    private val audioDeviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) = publishEarbudConnectionStatus()
        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) = publishEarbudConnectionStatus()
    }

    override fun onResume() {
        super.onResume()
        if (::audioManager.isInitialized) publishEarbudConnectionStatus()
        if (mediaSession != null) return
        mediaSession = MediaSession(this, "Klik camera").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onMediaButtonEvent(mediaButtonIntent: android.content.Intent): Boolean {
                    val event = mediaButtonIntent.getParcelableExtra<KeyEvent>(android.content.Intent.EXTRA_KEY_EVENT)
                    if (event?.action == KeyEvent.ACTION_DOWN) {
                        Log.i("KlikEvents", "Media session: ${KeyEvent.keyCodeToString(event.keyCode)}")
                        if (isMediaButton(event.keyCode)) {
                            Log.i("KlikEvents", "Shutter click: ${EarbudKeyService.pressShutter()}")
                        }
                        sink?.success(KeyEvent.keyCodeToString(event.keyCode))
                    }
                    return true
                }
            })
            setPlaybackState(
                PlaybackState.Builder()
                    .setActions(mediaActions)
                    .setState(PlaybackState.STATE_PAUSED, 0, 0f)
                    .build()
            )
            isActive = true
        }
    }

    override fun onDestroy() {
        if (::audioManager.isInitialized) audioManager.unregisterAudioDeviceCallback(audioDeviceCallback)
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        audioManager.registerAudioDeviceCallback(audioDeviceCallback, Handler(Looper.getMainLooper()))
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.klik/media_keys")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink = events }
                override fun onCancel(arguments: Any?) { sink = null }
            })
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.klik/earbud_status")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    connectionSink = events
                    publishEarbudConnectionStatus()
                }
                override fun onCancel(arguments: Any?) { connectionSink = null }
            })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.klik/camera_remote")
            .setMethodCallHandler { call, result ->
                if (call.method == "getEarbudStatus") {
                    result.success(earbudConnectionStatus())
                    return@setMethodCallHandler
                }
                if (call.method == "openBluetoothSettings") {
                    try {
                        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("BLUETOOTH_SETTINGS", error.message, null)
                    }
                    return@setMethodCallHandler
                }
                if (call.method != "openCamera") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val track = AudioTrack.Builder()
                        .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
                        .setAudioFormat(AudioFormat.Builder().setSampleRate(16000)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
                        .setBufferSizeInBytes(32000)
                        .setTransferMode(AudioTrack.MODE_STATIC)
                        .build()
                    track.write(ByteArray(32000), 0, 32000)
                    mediaSession?.setPlaybackState(PlaybackState.Builder()
                        .setActions(mediaActions)
                        .setState(PlaybackState.STATE_PLAYING, 0, 1f).build())
                    track.play()
                    Thread {
                        Thread.sleep(1100)
                        track.stop()
                        track.release()
                        mediaSession?.setPlaybackState(PlaybackState.Builder()
                            .setActions(mediaActions)
                            .setState(PlaybackState.STATE_PAUSED, 0, 0f).build())
                    }.start()
                    startActivity(Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA))
                    result.success(null)
                } catch (error: Exception) {
                    result.error("AUDIO_ROUTE", error.message, null)
                }
            }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent): Boolean {
        val key = KeyEvent.keyCodeToString(keyCode)
        if (isMediaButton(keyCode)) {
            sink?.success(key)
            return true
        }
        return super.onKeyDown(keyCode, event)
    }
}
