package com.unbound.generated

import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import com.unbound.generated.databinding.ActivityMainBinding
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat

class MainActivity : AppCompatActivity() {

    private lateinit var binding: ActivityMainBinding
    private lateinit var playerManager: PlayerManager

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivityMainBinding.inflate(layoutInflater)
        setContentView(binding.root)

        playerManager = PlayerManager(this)

        setupUI()
        checkPermissions()
    }

    private fun setupUI() {
        // Setup the player view
        playerManager.setPlayerView(binding.playerView)

        // Select Video Button
        binding.btnSelectVideo.setOnClickListener {
            val intent = Intent(Intent.ACTION_PICK)
            intent.type = "video/*"
            startActivityForResult(intent, 1001)
        }

        // Play/Pause Control (Custom)
        binding.btnPlayPause.setOnClickListener {
            if (playerManager.isPlaying) {
                playerManager.pause()
                binding.btnPlayPause.text = R.string.play // Use string resource usually
            } else {
                playerManager.play()
                binding.btnPlayPause.text = R.string.pause
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 1001 && resultCode == RESULT_OK) {
            data?.data?.let { uri ->
                playVideo(uri)
            }
        }
    }

    private fun playVideo(uri: Uri) {
        try {
            playerManager.playVideo(uri)
            Toast.makeText(this, "Playing Video...", Toast.LENGTH_SHORT).show()
        } catch (e: Exception) {
            Toast.makeText(this, "Error playing video: ${e.message}", Toast.LENGTH_LONG).show()
        }
    }

    private fun checkPermissions() {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest. permission.READ_EXTERNAL_STORAGE), 100)
        }
    }

    override fun onStop() {
        super.onStop()
        playerManager.releasePlayer()
    }

    override fun onDestroy() {
        super.onDestroy()
        playerManager.releasePlayer()
    }
}