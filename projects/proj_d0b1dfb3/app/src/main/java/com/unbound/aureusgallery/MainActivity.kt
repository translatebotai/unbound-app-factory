package com.unbound.aureusgallery

import android.Manifest
import android.app.PendingIntent
import android.content.ContentUris
import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.MediaStore
import android.view.ViewGroup
import android.widget.VideoView
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import coil.compose.AsyncImage
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Locale
import kotlin.math.roundToInt

private val Black = Color(0xFF000000)
private val CardBlack = Color(0xFF141414)
private val Gold = Color(0xFFD4AF37)

data class MediaEntry(
    val id: Long, val uri: Uri, val name: String, val date: Long,
    val isVideo: Boolean, val duration: Long, val mime: String
)

class MainActivity : ComponentActivity() {
    private val deleteResult = registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) {
        // The media provider has completed its confirmation flow; caller refreshes on return.
        refreshSignal++
    }
    @Volatile private var refreshSignal: Int = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = android.graphics.Color.BLACK
        window.navigationBarColor = android.graphics.Color.BLACK
        if (Build.VERSION.SDK_INT >= 29) {
            window.isNavigationBarContrastEnforced = false
            window.isStatusBarContrastEnforced = false
        }
        enableEdgeToEdge()
        MediaStoreContext.context = applicationContext
        setContent { AureusApp(this) }
    }

    fun deleteMedia(items: List<MediaEntry>, onLegacyResult: () -> Unit) {
        if (items.isEmpty()) return
        val uris = items.map { it.uri }
        try {
            if (Build.VERSION.SDK_INT >= 30) {
                val request = MediaStore.createDeleteRequest(contentResolver, uris)
                deleteResult.launch(IntentSenderRequest.Builder(request.intentSender).build())
            } else {
                val count = contentResolver.delete(uris.first(), null, null)
                if (count >= 0) onLegacyResult()
            }
        } catch (_: Exception) {
            // Android 10 may require recoverable security handling; request-based deletion is used on API 30+.
            onLegacyResult()
        }
    }
}

@Composable
private fun AureusApp(activity: MainActivity) {
    val context = LocalContext.current
    var granted by remember { mutableStateOf(hasMediaPermission(context)) }
    var media by remember { mutableStateOf(emptyList<MediaEntry>()) }
    var selected by remember { mutableStateOf(setOf<Long>()) }
    var viewerIndex by remember { mutableIntStateOf(-1) }
    var loading by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val haptic = LocalHapticFeedback.current
    val permissionLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) {
        granted = hasMediaPermission(context)
        if (granted) scope.launch { media = loadMedia(); selected = emptySet() }
    }
    val refresh: () -> Unit = {
        scope.launch { loading = true; media = loadMedia(); selected = emptySet(); loading = false }
    }

    LaunchedEffect(granted) { if (granted) refresh() }
    BackHandler(viewerIndex >= 0 || selected.isNotEmpty()) {
        if (viewerIndex >= 0) viewerIndex = -1 else selected = emptySet()
    }

    MaterialTheme(colorScheme = darkColorScheme(
        background = Black, surface = CardBlack, primary = Gold,
        onBackground = Color.White, onSurface = Color.White
    )) {
        Surface(Modifier.fillMaxSize(), color = Black) {
            when {
                !granted -> PermissionScreen {
                    val perms = if (Build.VERSION.SDK_INT >= 33)
                        arrayOf(Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VIDEO)
                    else arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
                    permissionLauncher.launch(perms)
                }
                viewerIndex >= 0 -> {
                    val photos = media.filter { !it.isVideo }
                    val initial = media.getOrNull(viewerIndex)
                    if (initial?.isVideo == true) {
                        VideoPlayerScreen(initial, onBack = { viewerIndex = -1 },
                            onShare = { shareMedia(context, listOf(initial)) },
                            onDelete = { activity.deleteMedia(listOf(initial)) { refresh() }; viewerIndex = -1 })
                    } else {
                        PhotoViewer(media, viewerIndex, onIndex = { viewerIndex = it },
                            onBack = { viewerIndex = -1 },
                            onShare = { entry -> shareMedia(context, listOf(entry)) },
                            onDelete = { entry ->
                                activity.deleteMedia(listOf(entry)) { refresh() }
                                viewerIndex = -1
                            })
                    }
                }
                else -> Column(Modifier.fillMaxSize().background(Black)) {
                    Row(
                        Modifier.fillMaxWidth().background(Black).padding(horizontal = 16.dp, vertical = 14.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        if (selected.isNotEmpty()) {
                            IconButton(onClick = { selected = emptySet() }) { Icon(Icons.Default.Close, null, tint = Gold) }
                            Text("${selected.size} Selected", color = Gold, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                            IconButton(onClick = {
                                selected = if (selected.size == media.size) emptySet() else media.map { it.id }.toSet()
                            }) { Icon(Icons.Default.DoneAll, "Select all", tint = Gold) }
                            IconButton(onClick = { shareMedia(context, media.filter { it.id in selected }) }) {
                                Icon(Icons.Default.Share, "Share", tint = Gold)
                            }
                            IconButton(onClick = {
                                val targets = media.filter { it.id in selected }
                                activity.deleteMedia(targets) { refresh() }
                            }) { Icon(Icons.Default.Delete, "Delete", tint = Gold) }
                        } else {
                            Text("AUREUS", color = Gold, fontSize = 21.sp, fontWeight = FontWeight.Black, letterSpacing = 3.sp)
                            Spacer(Modifier.weight(1f))
                            Text("${media.size} ITEMS", color = Color.Gray, fontSize = 11.sp)
                            IconButton(onClick = refresh) { Icon(Icons.Default.Refresh, null, tint = Gold) }
                        }
                    }
                    if (loading) LinearProgressIndicator(Modifier.fillMaxWidth(), color = Gold)
                    if (media.isEmpty() && !loading) Box(Modifier.fillMaxSize(), Alignment.Center) {
                        Text("No photos or videos found", color = Color.Gray)
                    } else LazyVerticalGrid(
                        columns = GridCells.Fixed(3),
                        contentPadding = PaddingValues(2.dp),
                        horizontalArrangement = Arrangement.spacedBy(2.dp),
                        verticalArrangement = Arrangement.spacedBy(2.dp)
                    ) {
                        items(media, key = { it.id }) { item ->
                            Box(Modifier.aspectRatio(1f).clip(RoundedCornerShape(2.dp)).background(CardBlack)
                                .pointerInput(selected, media) {
                                    detectTapGestures(
                                        onLongPress = {
                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                            vibrate(context)
                                            selected = selected + item.id
                                            clickSound()
                                        },
                                        onTap = {
                                            if (selected.isNotEmpty()) {
                                                selected = if (item.id in selected) selected - item.id else selected + item.id
                                                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                                vibrate(context); clickSound()
                                            } else viewerIndex = media.indexOfFirst { it.id == item.id }
                                        }
                                    )
                                }
                            ) {
                                AsyncImage(model = item.uri, contentDescription = item.name, modifier = Modifier.fillMaxSize())
                                if (item.isVideo) {
                                    Icon(Icons.Default.PlayCircle, null, tint = Color.White.copy(alpha = .9f),
                                        modifier = Modifier.align(Alignment.Center).size(34.dp))
                                    Text(formatTime(item.duration), color = Color.White, fontSize = 10.sp,
                                        modifier = Modifier.align(Alignment.BottomEnd).padding(4.dp)
                                            .background(Color.Black.copy(alpha = .7f), RoundedCornerShape(3.dp)).padding(horizontal = 4.dp, vertical = 2.dp))
                                }
                                if (item.id in selected) {
                                    Box(Modifier.fillMaxSize().background(Gold.copy(alpha = .32f)))
                                    Icon(Icons.Default.CheckCircle, null, tint = Gold,
                                        modifier = Modifier.align(Alignment.TopEnd).padding(6.dp))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

private fun hasMediaPermission(context: android.content.Context): Boolean {
    return if (Build.VERSION.SDK_INT >= 33)
        context.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == android.content.pm.PackageManager.PERMISSION_GRANTED &&
            context.checkSelfPermission(Manifest.permission.READ_MEDIA_VIDEO) == android.content.pm.PackageManager.PERMISSION_GRANTED
    else context.checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) == android.content.pm.PackageManager.PERMISSION_GRANTED
}

@Composable
private fun PermissionScreen(onAllow: () -> Unit) {
    Box(Modifier.fillMaxSize().background(Black).padding(28.dp), Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Icon(Icons.Default.PhotoLibrary, null, tint = Gold, modifier = Modifier.size(64.dp))
            Spacer(Modifier.height(22.dp))
            Text("AUREUS GALLERY", color = Gold, fontSize = 24.sp, fontWeight = FontWeight.Bold, letterSpacing = 2.sp)
            Spacer(Modifier.height(12.dp))
            Text("Allow access to photos and videos to build your private device timeline.",
                color = Color.LightGray, textAlign = androidx.compose.ui.text.style.TextAlign.Center)
            Spacer(Modifier.height(28.dp))
            Button(onClick = onAllow, colors = ButtonDefaults.buttonColors(containerColor = Gold, contentColor = Black)) {
                Text("Allow Gallery Access", fontWeight = FontWeight.Bold)
            }
        }
    }
}

private object MediaStoreContext { var context: android.content.Context? = null }

private suspend fun loadMedia(): List<MediaEntry> = withContext(Dispatchers.IO) {
    val context = MediaStoreContext.context ?: return@withContext emptyList()
    val collection = MediaStore.Files.getContentUri("external")
    val projection = arrayOf(
        MediaStore.Files.FileColumns._ID, MediaStore.Files.FileColumns.MEDIA_TYPE,
        MediaStore.MediaColumns.DISPLAY_NAME, MediaStore.MediaColumns.DATE_ADDED,
        MediaStore.MediaColumns.MIME_TYPE, MediaStore.Video.VideoColumns.DURATION
    )
    val selection = "${MediaStore.Files.FileColumns.MEDIA_TYPE}=? OR ${MediaStore.Files.FileColumns.MEDIA_TYPE}=?"
    val args = arrayOf(MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE.toString(),
        MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO.toString())
    val result = mutableListOf<MediaEntry>()
    context.contentResolver.query(collection, projection, selection, args,
        "${MediaStore.MediaColumns.DATE_ADDED} DESC")?.use { cursor ->
        val idCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
        val typeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MEDIA_TYPE)
        val nameCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
        val dateCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DATE_ADDED)
        val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.MIME_TYPE)
        val durationCol = cursor.getColumnIndex(MediaStore.Video.VideoColumns.DURATION)
        while (cursor.moveToNext()) {
            val id = cursor.getLong(idCol)
            val video = cursor.getInt(typeCol) == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO
            val base = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            result += MediaEntry(id, ContentUris.withAppendedId(base, id), cursor.getString(nameCol) ?: "",
                cursor.getLong(dateCol), video, if (durationCol >= 0 && video) cursor.getLong(durationCol) else 0L,
                cursor.getString(mimeCol) ?: "application/octet-stream")
        }
    }
    result
}

private fun shareMedia(context: android.content.Context, entries: List<MediaEntry>) {
    if (entries.isEmpty()) return
    val intent = if (entries.size == 1) Intent(Intent.ACTION_SEND).apply {
        type = entries[0].mime
        putExtra(Intent.EXTRA_STREAM, entries[0].uri)
    } else Intent(Intent.ACTION_SEND_MULTIPLE).apply {
        type = "*/*"
        putParcelableArrayListExtra(Intent.EXTRA_STREAM, ArrayList(entries.map { it.uri }))
    }
    intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    context.startActivity(Intent.createChooser(intent, "Share media"))
}

private fun vibrate(context: android.content.Context) {
    try {
        if (Build.VERSION.SDK_INT >= 31) {
            val manager = context.getSystemService(VibratorManager::class.java)
            manager.defaultVibrator.vibrate(VibrationEffect.createOneShot(32, 180))
        } else {
            @Suppress("DEPRECATION")
            (context.getSystemService(android.content.Context.VIBRATOR_SERVICE) as Vibrator)
                .vibrate(VibrationEffect.createOneShot(32, 180))
        }
    } catch (_: Exception) { }
}


private fun clickSound() {
    try {
        val tone = ToneGenerator(AudioManager.STREAM_SYSTEM, 75)
        tone.startTone(ToneGenerator.TONE_PROP_BEEP, 45)
        tone.release()
    } catch (_: Exception) {
        // Ignore audio errors without interrupting gallery operations.
    }
}

private fun formatTime(ms: Long): String {
    val seconds = (ms / 1000).coerceAtLeast(0)
    return String.format(Locale.US, "%02d:%02d", seconds / 60, seconds % 60)
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun PhotoViewer(
    media: List<MediaEntry>, initial: Int, onIndex: (Int) -> Unit, onBack: () -> Unit,
    onShare: (MediaEntry) -> Unit, onDelete: (MediaEntry) -> Unit
) {
    val pager = rememberPagerState(initialPage = initial, pageCount = { media.size })
    var chrome by remember { mutableStateOf(true) }
    var scale by remember { mutableFloatStateOf(1f) }
    var offset by remember { mutableStateOf(Offset.Zero) }
    var lastTap by remember { mutableStateOf(0L) }
    var tapPoint by remember { mutableStateOf(Offset.Zero) }
    val animatedScale by animateFloatAsState(scale, label = "photoZoom")
    LaunchedEffect(chrome) { if (chrome) { delay(2500); chrome = false } }
    LaunchedEffect(pager.currentPage) { onIndex(pager.currentPage); scale = 1f; offset = Offset.Zero }
    Box(Modifier.fillMaxSize().background(Black).pointerInput(pager.currentPage) {
        detectTapGestures(onTap = { point ->
            val now = System.currentTimeMillis()
            if (now - lastTap < 300) {
                scale = if (scale > 1f) 1f else 2.75f
                tapPoint = point
                offset = if (scale > 1f) Offset((size.width / 2f - point.x) * .45f, (size.height / 2f - point.y) * .45f) else Offset.Zero
            } else chrome = !chrome
            lastTap = now
        })
    }) {
        HorizontalPager(state = pager, modifier = Modifier.fillMaxSize(), userScrollEnabled = scale == 1f) { page ->
            val entry = media[page]
            if (!entry.isVideo) {
                AsyncImage(model = entry.uri, contentDescription = entry.name, modifier = Modifier.fillMaxSize()
                    .pointerInput(page) {
                        detectTransformGestures { _, pan, zoom, _ ->
                            scale = (scale * zoom).coerceIn(1f, 5f)
                            offset = if (scale > 1f) offset + pan else Offset.Zero
                        }
                    }.graphicsLayer {
                        scaleX = animatedScale; scaleY = animatedScale
                        translationX = offset.x; translationY = offset.y
                    })
            } else Box(Modifier.fillMaxSize(), Alignment.Center) {
                Text("Video", color = Gold)
            }
        }
        if (chrome) {
            Row(Modifier.fillMaxWidth().align(Alignment.TopCenter).background(Color.Black.copy(alpha = .65f)).padding(8.dp),
                verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, null, tint = Gold) }
                Column(Modifier.weight(1f)) {
                    Text(media.getOrNull(pager.currentPage)?.name ?: "", color = Color.White, maxLines = 1)
                    Text("Photo ${pager.currentPage + 1} of ${media.size}", color = Color.Gray, fontSize = 11.sp)
                }
                IconButton(onClick = { media.getOrNull(pager.currentPage)?.let(onShare) }) { Icon(Icons.Default.Share, null, tint = Gold) }
                IconButton(onClick = { media.getOrNull(pager.currentPage)?.let(onDelete) }) { Icon(Icons.Default.Delete, null, tint = Gold) }
            }
        }
    }
}

@Composable
private fun VideoPlayerScreen(
    entry: MediaEntry, onBack: () -> Unit, onShare: () -> Unit, onDelete: () -> Unit
) {
    var videoView by remember { mutableStateOf<VideoView?>(null) }
    var playing by remember { mutableStateOf(false) }
    var controls by remember { mutableStateOf(true) }
    var duration by remember { mutableIntStateOf(entry.duration.toInt()) }
    var position by remember { mutableIntStateOf(0) }
    var muted by remember { mutableStateOf(false) }
    var seekLabel by remember { mutableStateOf("") }
    var lastTap by remember { mutableLongStateOf(0L) }
    var lastX by remember { mutableFloatStateOf(0f) }
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    DisposableEffect(entry.uri) {
        onDispose { try { videoView?.stopPlayback() } catch (_: Exception) { } }
    }
    LaunchedEffect(videoView) {
        while (videoView != null) {
            try {
                val v = videoView!!
                if (v.isPlaying) { position = v.currentPosition; duration = v.duration.coerceAtLeast(0); playing = true }
            } catch (_: Exception) { }
            delay(250)
        }
    }
    LaunchedEffect(controls) { if (controls) { delay(3500); controls = false } }
    LaunchedEffect(seekLabel) { if (seekLabel.isNotEmpty()) { delay(700); seekLabel = "" } }

    Box(Modifier.fillMaxSize().background(Black).pointerInput(entry.uri) {
        detectTapGestures(onTap = { point ->
            val now = System.currentTimeMillis()
            if (now - lastTap < 280) {
                val delta = if (point.x >= size.width / 2f) 10_000 else -10_000
                val target = ((videoView?.currentPosition ?: 0) + delta).coerceIn(0, duration.coerceAtLeast(0))
                videoView?.seekTo(target)
                position = target
                seekLabel = if (delta > 0) "+10s  ⏩" else "⏪  -10s"
                controls = true
            } else controls = !controls
            lastTap = now
        })
    }) {
        AndroidView(factory = { ctx ->
            VideoView(ctx).apply {
                layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
                setVideoURI(entry.uri)
                setOnPreparedListener { player ->
                    player.isLooping = false
                    duration = player.duration
                    start(); playing = true
                }
                setOnCompletionListener { playing = false; controls = true }
                videoView = this
            }
        }, modifier = Modifier.fillMaxSize(), update = { if (videoView !== it) videoView = it })
        if (seekLabel.isNotEmpty()) Text(seekLabel, color = Gold, fontSize = 26.sp, fontWeight = FontWeight.Bold,
            modifier = Modifier.align(Alignment.Center).background(Color.Black.copy(alpha = .55f), RoundedCornerShape(12.dp)).padding(18.dp))
        if (controls) {
            Row(Modifier.fillMaxWidth().align(Alignment.TopCenter).background(Color.Black.copy(alpha = .68f)).padding(8.dp),
                verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, null, tint = Gold) }
                Text(entry.name, color = Color.White, modifier = Modifier.weight(1f), maxLines = 1)
                IconButton(onClick = onShare) { Icon(Icons.Default.Share, null, tint = Gold) }
                IconButton(onClick = onDelete) { Icon(Icons.Default.Delete, null, tint = Gold) }
            }
            IconButton(onClick = {
                val v = videoView ?: return@IconButton
                if (v.isPlaying) { v.pause(); playing = false } else { v.start(); playing = true }
            }, modifier = Modifier.align(Alignment.Center).size(72.dp).background(Color.Black.copy(alpha = .4f), RoundedCornerShape(50))) {
                Icon(if (playing) Icons.Default.Pause else Icons.Default.PlayArrow, null, tint = Gold, modifier = Modifier.size(44.dp))
            }
            Column(Modifier.fillMaxWidth().align(Alignment.BottomCenter).background(Color.Black.copy(alpha = .78f)).padding(horizontal = 14.dp, vertical = 10.dp)) {
                Slider(value = position.toFloat().coerceIn(0f, duration.coerceAtLeast(1).toFloat()),
                    onValueChange = { position = it.roundToInt() },
                    onValueChangeFinished = { videoView?.seekTo(position) },
                    valueRange = 0f..duration.coerceAtLeast(1).toFloat(),
                    colors = SliderDefaults.colors(thumbColor = Gold, activeTrackColor = Gold))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("${formatTime(position.toLong())} / ${formatTime(duration.toLong())}", color = Color.White, fontSize = 12.sp)
                    Spacer(Modifier.weight(1f))
                    IconButton(onClick = {
                        muted = !muted
                        try {
                            val field = android.media.MediaPlayer::class.java
                            // VideoView exposes no public mute API; audio focus/volume is adjusted through system stream.
                            val audio = context.getSystemService(android.content.Context.AUDIO_SERVICE) as AudioManager
                            audio.setStreamVolume(AudioManager.STREAM_MUSIC, if (muted) 0 else audio.getStreamVolume(AudioManager.STREAM_MUSIC), 0)
                        } catch (_: Exception) { }
                    }) { Icon(if (muted) Icons.Default.VolumeOff else Icons.Default.VolumeUp, null, tint = Gold) }
                }
            }
        }
    }
}
