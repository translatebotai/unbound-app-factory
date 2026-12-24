package com.unbound.generated

import android.content.Context
import android.net.Uri
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView

/**
 * PlayerManager encapsulates the Media3 ExoPlayer logic.
 * It handles the lifecycle of the player, media loading, and playback controls.
 */
class PlayerManager(
    private val context: Context,
    private val playerView: PlayerView
) {
    private var player: ExoPlayer? = null

    init {
        initializePlayer()
    }

    private fun initializePlayer() {
        player = ExoPlayer.Builder(context).build().apply {
            playWhenReady = true
            setAudioAttributes(androidx.media3.common.AudioAttributes.DEFAULT)
            // Bind the player to the view
            playerView.player = this
        }
    }

    /**
     * Loads a video from a given URI and starts playback.
     * @param videoUri The URI of the video file to be played.
     */
    fun playVideo(videoUri: Uri) {
        val mediaItem = MediaItem.fromUri(videoUri)
        player?.apply {
            setMediaItem(mediaItem)
            prepare()
            play()
        }
    }

    /**
     * Seeks the playback to a specific position in milliseconds.
     * @param positionMs The target position in milliseconds.
     */
    fun seekTo(positionMs: Long) {
        player?.seekTo(positionMs)
    }

    fun playPause() {
        player?.let {
            if (it.isPlaying) {
                it.pause()
            } else {
                it.play()
            }
        }
    }

    /**
     * Releases the player resources to prevent memory leaks.
     */
    fun releasePlayer() {
        player?.apply {
            stop()
            release()
        }
        player = null
    }

    /**
     * Sets a listener to observe playback state changes.
     */
    fun setPlayerListener(listener: Player.Listener) {
        player?.addListener(listener)
    }

    /**
     * Returns the current playback position.
     */
    fun getCurrentPosition(): Long {
        return player?.currentPosition ?: 0L
    }

    /**
     * Returns the total duration of the current media.
     */
    fun getDuration(): Long {
        return player?.duration ?: 0L
    }
}