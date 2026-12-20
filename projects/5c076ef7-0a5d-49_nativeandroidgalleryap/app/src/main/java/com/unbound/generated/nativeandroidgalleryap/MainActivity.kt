package com.unbound.generated.nativeandroidgalleryap

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.core.content.ContextCompat
import com.unbound.generated.nativeandroidgalleryap.data.MediaRepository
import com.unbound.generated.nativeandroidgalleryap.model.FolderGroup
import com.unbound.generated.nativeandroidgalleryap.model.PhotoItem
import com.unbound.generated.nativeandroidgalleryap.ui.screens.FolderDetailScreen
import com.unbound.generated.nativeandroidgalleryap.ui.screens.FolderListScreen
import com.unbound.generated.nativeandroidgalleryap.ui.screens.PhotoViewerScreen
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {

    private val mediaRepository by lazy { MediaRepository(applicationContext) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            NativeGalleryTheme {
                MainGalleryApp(mediaRepository = mediaRepository)
            }
        }
    }
}

fun triggerVibration(context: Context) {
    try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            val vibrator = vibratorManager.defaultVibrator
            vibrator.vibrate(VibrationEffect.createOneShot(50, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            @Suppress("DEPRECATION")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(50, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                vibrator.vibrate(50)
            }
        }
    } catch (e: Exception) {
        e.printStackTrace()
    }
}

@Composable
fun MainGalleryApp(mediaRepository: MediaRepository) {
    val context = LocalContext.current
    val coroutineScope = rememberCoroutineScope()

    val permissionString = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        Manifest.permission.READ_MEDIA_IMAGES
    } else {
        Manifest.permission.READ_EXTERNAL_STORAGE
    }

    var hasPermission by remember {
        mutableStateOf(
            ContextCompat.checkSelfPermission(context, permissionString) == PackageManager.PERMISSION_GRANTED
        )
    }

    var folders by remember { mutableStateOf<List<FolderGroup>>(emptyList()) }
    var isLoading by remember { mutableStateOf(false) }

    // Navigation states
    var selectedFolder by remember { mutableStateOf<FolderGroup?>(null) }
    var selectedPhoto by remember { mutableStateOf<PhotoItem?>(null) }

    // Delete permission sender launcher for Android 10+ scoped storage deletion request
    var pendingDeleteIntentSender by remember { mutableStateOf<android.content.IntentSender?>(null) }
    val deleteLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.StartIntentSenderForResult()
    ) { result ->
        if (result.resultCode == android.app.Activity.RESULT_OK) {
            // Reload folders after successful deletion
            coroutineScope.launch {
                isLoading = true
                folders = mediaRepository.fetchMediaFolders()
                // Update selectedFolder if active
                selectedFolder?.let { curFolder ->
                    val refreshed = folders.find { it.bucketId == curFolder.bucketId }
                    selectedFolder = refreshed
                }
                isLoading = false
            }
        }
    }

    val permissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { granted: Boolean ->
        hasPermission = granted
        if (granted) {
            coroutineScope.launch {
                isLoading = true
                folders = mediaRepository.fetchMediaFolders()
                isLoading = false
            }
        }
    }

    LaunchedEffect(hasPermission) {
        if (hasPermission) {
            isLoading = true
            folders = mediaRepository.fetchMediaFolders()
            isLoading = false
        }
    }

    Surface(
        modifier = Modifier.fillMaxSize(),
        color = MaterialTheme.colorScheme.background
    ) {
        if (!hasPermission) {
            PermissionRequestScreen(
                onRequestPermission = {
                    permissionLauncher.launch(permissionString)
                }
            )
        } else if (isLoading) {
            Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator(color = MaterialTheme.colorScheme.primary)
            }
        } else {
            when {
                selectedPhoto != null -> {
                    // Find index of photo in current folder if available
                    val photosList = selectedFolder?.photos ?: listOf(selectedPhoto!!)
                    PhotoViewerScreen(
                        photos = photosList,
                        initialPhoto = selectedPhoto!!,
                        onBack = { selectedPhoto = null },
                        mediaRepository = mediaRepository,
                        onPhotosDeleted = { deletedUris ->
                            coroutineScope.launch {
                                isLoading = true
                                folders = mediaRepository.fetchMediaFolders()
                                selectedFolder?.let { cur ->
                                    selectedFolder = folders.find { it.bucketId == cur.bucketId }
                                }
                                selectedPhoto = null
                                isLoading = false
                            }
                        },
                        onRequestDeleteIntent = { intentSender ->
                            deleteLauncher.launch(IntentSenderRequest.Builder(intentSender).build())
                        }
                    )
                }
                selectedFolder != null -> {
                    FolderDetailScreen(
                        folder = selectedFolder!!,
                        onBack = { selectedFolder = null },
                        onPhotoClick = { photo -> selectedPhoto = photo },
                        mediaRepository = mediaRepository,
                        onPhotosDeleted = {
                            coroutineScope.launch {
                                isLoading = true
                                folders = mediaRepository.fetchMediaFolders()
                                selectedFolder?.let { cur ->
                                    selectedFolder = folders.find { it.bucketId == cur.bucketId }
                                }
                                isLoading = false
                            }
                        },
                        onRequestDeleteIntent = { intentSender ->
                            deleteLauncher.launch(IntentSenderRequest.Builder(intentSender).build())
                        }
                    )
                }
                else -> {
                    FolderListScreen(
                        folders = folders,
                        onFolderClick = { folder -> selectedFolder = folder }
                    )
                }
            }
        }
    }
}

@Composable
fun PermissionRequestScreen(onRequestPermission: () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            Text(
                text = "Storage Permission Required",
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onBackground
            )
            Text(
                text = "Please grant permission to access your device photos so we can organize your WhatsApp, Chrome, Camera and other media folders.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = androidx.compose.ui.text.style.TextAlign.Center
            )
            Button(
                onClick = onRequestPermission,
                colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.primary)
            ) {
                Text("Grant Permission")
            }
        }
    }
}

@Composable
fun NativeGalleryTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = androidx.compose.ui.graphics.Color(0xFF6750A4),
            secondary = androidx.compose.ui.graphics.Color(0xFF625B71),
            background = androidx.compose.ui.graphics.Color(0xFF1C1B1F),
            surface = androidx.compose.ui.graphics.Color(0xFF1C1B1F),
            onBackground = androidx.compose.ui.graphics.Color(0xFFE6E1E5),
            onSurface = androidx.compose.ui.graphics.Color(0xFFE6E1E5)
        ),
        content = content
    )
}
