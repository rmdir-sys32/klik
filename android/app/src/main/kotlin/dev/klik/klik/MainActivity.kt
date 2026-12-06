package dev.klik.klik

import android.view.KeyEvent
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.provider.MediaStore
import android.util.Log
import android.media.session.MediaSession
import android.media.session.PlaybackState
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sink: EventChannel.EventSink? = null
    private var mediaSession: MediaSession? = null

    override fun onResume() {
        super.onResume()
        if (mediaSession != null) return
        mediaSession = MediaSession(this, "Klik camera").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onMediaButtonEvent(mediaButtonIntent: android.content.Intent): Boolean {
                    val event = mediaButtonIntent.getParcelableExtra<KeyEvent>(android.content.Intent.EXTRA_KEY_EVENT)
                    if (event?.action == KeyEvent.ACTION_DOWN) {
                        Log.i("KlikEvents", "Media session: ${KeyEvent.keyCodeToString(event.keyCode)}")
                        if (event.keyCode == KeyEvent.KEYCODE_MEDIA_PLAY ||
                            event.keyCode == KeyEvent.KEYCODE_MEDIA_PAUSE ||
                            event.keyCode == KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE) {
                            Log.i("KlikEvents", "Shutter click: ${EarbudKeyService.pressShutter()}")
                        }
                        sink?.success(KeyEvent.keyCodeToString(event.keyCode))
                    }
                    return true
                }
            })
            setPlaybackState(
                PlaybackState.Builder()
                    .setActions(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE)
                    .setState(PlaybackState.STATE_PAUSED, 0, 0f)
                    .build()
            )
            isActive = true
        }
    }

    override fun onDestroy() {
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.klik/media_keys")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink = events }
                override fun onCancel(arguments: Any?) { sink = null }
            })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.klik/camera_remote")
            .setMethodCallHandler { call, result ->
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
                        .setActions(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE)
                        .setState(PlaybackState.STATE_PLAYING, 0, 1f).build())
                    track.play()
                    Thread {
                        Thread.sleep(1100)
                        track.stop()
                        track.release()
                        mediaSession?.setPlaybackState(PlaybackState.Builder()
                            .setActions(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE)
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
        if (key.startsWith("KEYCODE_MEDIA_")) {
            sink?.success(key)
            return true
        }
        return super.onKeyDown(keyCode, event)
    }
}
