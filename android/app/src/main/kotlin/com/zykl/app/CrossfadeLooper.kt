package com.zykl.app

import android.content.Context
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * Plays a vinyl soundscape on an endless loop without a seam. MediaPlayer's own looping jumps straight from the last
 * sample back to the first, and a recording rarely ends where it began (a piece of music never does), so the jump was
 * heard as an abrupt restart. Here two players take turns on the same file: over the last [CROSSFADE_MS] of one, the
 * next starts and the two cross with an equal-power fade, so the level never dips and the seam can't be heard.
 */
class CrossfadeLooper(private val context: Context) {
    companion object {
        private const val CROSSFADE_MS = 3000L
        private const val STEP_MS = 40L
    }

    private val handler = Handler(Looper.getMainLooper())
    private var current: MediaPlayer? = null
    private var incoming: MediaPlayer? = null

    /** The next take, opened and prepared a little before the crossfade so the crossing starts on time. */
    private var standby: MediaPlayer? = null
    private var assetPath: String? = null
    private var volume = 1f

    /** 0..1 progress of a crossfade under way, or null. */
    private var fade: Float? = null

    /** The fade length for this file: never more than a third of it, for very short loops. */
    private var fadeMs = CROSSFADE_MS

    val isPlaying: Boolean
        get() = try {
            current?.isPlaying == true
        } catch (_: Exception) {
            false
        }

    fun start(path: String, vol: Float) {
        stop()
        assetPath = path
        volume = vol
        val player = open(path) ?: return
        current = player
        fadeMs = min(CROSSFADE_MS, (player.duration / 3).toLong().coerceAtLeast(200L))
        player.setVolume(volume, volume)
        player.start()
        scheduleCrossfade(player)
    }

    fun setVolume(vol: Float) {
        volume = vol
        applyVolumes()
    }

    fun stop() {
        handler.removeCallbacksAndMessages(null)
        fade = null
        releasePlayer(standby)
        standby = null
        releasePlayer(incoming)
        incoming = null
        releasePlayer(current)
        current = null
    }

    fun release() = stop()

    private fun open(path: String): MediaPlayer? = try {
        val fd = try {
            context.assets.openFd(path)
        } catch (_: Exception) {
            context.assets.openFd(path.removePrefix("flutter_assets/"))
        }
        MediaPlayer().apply {
            fd.use { setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            isLooping = false
            prepare()
        }
    } catch (_: Exception) {
        null
    }

    /** Prepares the next take two seconds ahead, and starts it [fadeMs] before this one ends. */
    private fun scheduleCrossfade(player: MediaPlayer) {
        val left = try {
            (player.duration - player.currentPosition).toLong()
        } catch (_: Exception) {
            return
        }
        val crossAt = (left - fadeMs).coerceAtLeast(0L)
        handler.postDelayed({
            if (standby == null) assetPath?.let { standby = open(it) }
        }, (crossAt - 2000L).coerceAtLeast(0L))
        handler.postDelayed({ beginCrossfade() }, crossAt)
    }

    private fun beginCrossfade() {
        val path = assetPath ?: return
        val next = standby ?: open(path) ?: return
        standby = null
        incoming = next
        fade = 0f
        applyVolumes()
        next.start()
        val startedAt = android.os.SystemClock.uptimeMillis()
        handler.post(object : Runnable {
            override fun run() {
                val t = ((android.os.SystemClock.uptimeMillis() - startedAt).toFloat() / fadeMs).coerceIn(0f, 1f)
                fade = t
                applyVolumes()
                if (t < 1f) {
                    handler.postDelayed(this, STEP_MS)
                } else {
                    releasePlayer(current)
                    current = incoming
                    incoming = null
                    fade = null
                    applyVolumes()
                    current?.let { scheduleCrossfade(it) }
                }
            }
        })
    }

    private fun applyVolumes() {
        val t = fade
        try {
            if (t == null) {
                current?.setVolume(volume, volume)
            } else {
                // Equal power: the summed loudness stays level through the crossing.
                val out = volume * cos(t * PI / 2).toFloat()
                val inn = volume * sin(t * PI / 2).toFloat()
                current?.setVolume(out, out)
                incoming?.setVolume(inn, inn)
            }
        } catch (_: Exception) {
        }
    }

    private fun releasePlayer(player: MediaPlayer?) {
        try {
            if (player?.isPlaying == true) player.stop()
        } catch (_: Exception) {
        }
        try {
            player?.release()
        } catch (_: Exception) {
        }
    }
}
