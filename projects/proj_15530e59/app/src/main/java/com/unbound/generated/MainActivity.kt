package com.unbound.generated

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.unbound.generated.model.PhotoFolder
import com.unbound.generated.model.PhotoItem
import com.unbound.generated.ui.GalleryViewModel
import com.unbound.generated.ui.components.FolderCard
import com.unbound.generated.ui.components.PhotoGrid
import com.unbound.generated.ui.components.PhotoViewer
import com.unbound.generated.ui.theme.UnboundGalleryTheme
import com.unbound.generated.utils.Feedback
import kotlinx.coroutines.launch

sealed class Screen {
    object Albums : Screen()
    data class FolderDetail(val folder: PhotoFolder) : Screen()
    data class Viewer(val index: Int) : Screen()
}

class MainActivity : ComponentActivity() {
    private val vm: GalleryViewModel by viewModels()
    private var pendingDeleteIds: Set<Long> = emptySet()
    private var onDeleteDone: (() -> Unit)? = null

    private val deleteLauncher = registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
        if (result.resultCode == Activity.RESULT_OK) {
            vm.removeDeleted(pendingDeleteIds)
            Toast.makeText(this, "Deleted", Toast.LENGTH_SHORT).show()
            onDeleteDone?.invoke()
        } else {
            Toast.makeText(this, "Delete cancelled", Toast.LENGTH_SHORT).show()
        }
        pendingDeleteIds = emptySet()
    }

    private val permissionLauncher = registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { grants ->
        val granted = grants.values.any { it }
        if (granted) vm.loadFolders(this)
    }

    private fun hasPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= 33) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requestPermission() {
        if (Build.VERSION.SDK_INT >= 33) {
            permissionLauncher.launch(arrayOf(Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VIDEO))
        } else {
            permissionLauncher.launch(arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE))
        }
    }

    private fun sharePhotos(context: android.content.Context, photos: List<PhotoItem>) {
        if (photos.isEmpty()) return
        val uris = ArrayList<Uri>(photos.map { it.uri })
        val intent = Intent().apply {
            action = if (uris.size == 1) Intent.ACTION_SEND else Intent.ACTION_SEND_MULTIPLE
            type = "image/*"
            if (uris.size == 1) putExtra(Intent.EXTRA_STREAM, uris[0])
            else putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(intent, "Share photos"))
    }

    private fun deletePhotos(photos: List<PhotoItem>, onDone: () -> Unit) {
        if (photos.isEmpty()) return
        pendingDeleteIds = photos.map { it.id }.toSet()
        onDeleteDone = onDone
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val req = MediaStore.createDeleteRequest(contentResolver, photos.map { it.uri })
                deleteLauncher.launch(IntentSenderRequest.Builder(req.intentSender).build())
            } catch (e: Exception) {
                // Fallback direct delete for older flows
                var deleted = 0
                photos.forEach {
                    try { if (contentResolver.delete(it.uri, null, null) > 0) deleted++ } catch (ex: Exception) {}
                }
                if (deleted > 0) vm.removeDeleted(pendingDeleteIds)
                onDone()
            }
        } else {
            var deleted = 0
            photos.forEach {
                try { if (contentResolver.delete(it.uri, null, null) > 0) deleted++ } catch (e: Exception) {}
            }
            if (deleted > 0) vm.removeDeleted(pendingDeleteIds)
            onDone()
        }
    }

    @OptIn(ExperimentalMaterial3Api::class)
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (hasPermission()) vm.loadFolders(this)

        setContent {
            UnboundGalleryTheme {
                val context = LocalContext.current
                val folders by vm.folders.collectAsState()
                val currentPhotos by vm.currentPhotos.collectAsState()
                val currentFolder by vm.currentFolder.collectAsState()
                val selectedIds by vm.selectedIds.collectAsState()
                val selectionMode by vm.selectionMode.collectAsState()
                val isLoading by vm.isLoading.collectAsState()

                var screen by remember { mutableStateOf<Screen>(Screen.Albums) }
                var bottomTab by remember { mutableStateOf(0) } // 0 Photos, 1 Videos
                var showDeleteDialog by remember { mutableStateOf(false) }
                var viewerIndex by remember { mutableStateOf(0) }
                var permissionGranted by remember { mutableStateOf(hasPermission()) }
                val scope = rememberCoroutineScope()

                // Permission re-check on resume
                LaunchedEffect(Unit) { permissionGranted = hasPermission() }

                if (screen is Screen.Viewer) {
                    PhotoViewer(
                        photos = currentPhotos,
                        initialIndex = viewerIndex,
                        onBack = { screen = currentFolder?.let { Screen.FolderDetail(it) } ?: Screen.Albums },
                        onDeleteCurrent = { photo ->
                            deletePhotos(listOf(photo)) {
                                if (currentPhotos.size <= 1) screen = currentFolder?.let { Screen.FolderDetail(it) } ?: Screen.Albums
                            }
                        },
                        onShareCurrent = { photo -> sharePhotos(context, listOf(photo)) }
                    )
                    return@UnboundGalleryTheme
                }

                Scaffold(
                    topBar = {
                        if (selectionMode) {
                            TopAppBar(
                                title = { Text("${selectedIds.size} selected", fontWeight = FontWeight.Bold) },
                                navigationIcon = {
                                    IconButton(onClick = { vm.clearSelection() }) { Icon(Icons.Default.Close, null) }
                                },
                                actions = {
                                    IconButton(onClick = { vm.selectAll(); Feedback.selectTick(context) }) { Icon(Icons.Default.SelectAll, "Select All") }
                                    IconButton(onClick = {
                                        val selectedPhotos = currentPhotos.filter { selectedIds.contains(it.id) }
                                        sharePhotos(context, selectedPhotos)
                                    }) { Icon(Icons.Default.Share, "Share") }
                                    IconButton(onClick = { showDeleteDialog = true }) { Icon(Icons.Default.Delete, "Delete") }
                                },
                                colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.White)
                            )
                        } else {
                            TopAppBar(
                                title = {
                                    Text(
                                        when (screen) {
                                            is Screen.Albums -> "Gallery"
                                            is Screen.FolderDetail -> (screen as Screen.FolderDetail).folder.displayName
                                            else -> "Gallery"
                                        },
                                        fontWeight = FontWeight.Bold, fontSize = 22.sp
                                    )
                                },
                                navigationIcon = {
                                    if (screen is Screen.FolderDetail) {
                                        IconButton(onClick = { screen = Screen.Albums; vm.clearSelection() }) { Icon(Icons.Default.ArrowBack, null) }
                                    }
                                },
                                colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.White)
                            )
                        }
                    },
                    bottomBar = {
                        if (!selectionMode) {
                            NavigationBar(containerColor = Color.White, tonalElevation = 2.dp) {
                                NavigationBarItem(
                                    selected = bottomTab == 0,
                                    onClick = { bottomTab = 0 },
                                    icon = { Icon(Icons.Default.PhotoLibrary, null, modifier = Modifier.size(30.dp)) },
                                    label = { Text("Photos", fontWeight = if (bottomTab == 0) FontWeight.Bold else FontWeight.Normal) }
                                )
                                NavigationBarItem(
                                    selected = bottomTab == 1,
                                    onClick = { bottomTab = 1 },
                                    icon = { Icon(Icons.Default.VideoLibrary, null, modifier = Modifier.size(30.dp)) },
                                    label = { Text("Videos", fontWeight = if (bottomTab == 1) FontWeight.Bold else FontWeight.Normal) }
                                )
                            }
                        }
                    },
                    containerColor = Color.White
                ) { padding ->
                    Box(Modifier.fillMaxSize().padding(padding).background(Color.White)) {
                        if (!permissionGranted) {
                            // Permission screen
                            Column(Modifier.fillMaxSize().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                                Icon(Icons.Default.PhotoLibrary, null, modifier = Modifier.size(84.dp), tint = Color(0xFF111111))
                                Spacer(Modifier.height(16.dp))
                                Text("Photos dekhne ke liye permission chahiye", fontWeight = FontWeight.Bold, fontSize = 19.sp)
                                Spacer(Modifier.height(8.dp))
                                Text("Aapke phone ke photos aur folders dikhane ke liye gallery ko media access chahiye.", color = Color(0xFF6B7280))
                                Spacer(Modifier.height(20.dp))
                                Button(onClick = { requestPermission(); permissionGranted = hasPermission() }, colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF111111)), modifier = Modifier.fillMaxWidth().height(52.dp), shape = RoundedCornerShape(14.dp)) {
                                    Text("Allow Access")
                                }
                            }
                        } else if (bottomTab == 1) {
                            // Videos placeholder - next update
                            Column(Modifier.fillMaxSize().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                                Icon(Icons.Default.VideoLibrary, null, modifier = Modifier.size(84.dp), tint = Color(0xFF9CA3AF))
                                Spacer(Modifier.height(16.dp))
                                Text("Videos Coming in Next Update", fontWeight = FontWeight.Bold, fontSize = 20.sp)
                                Spacer(Modifier.height(8.dp))
                                Text("Is update me sirf Photos available hain. Videos wala section agle update me full support ke saath aayega.", color = Color(0xFF6B7280))
                            }
                        } else if (screen is Screen.Albums) {
                            if (isLoading && folders.isEmpty()) {
                                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = Color(0xFF111111)) }
                            } else if (folders.isEmpty()) {
                                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Text("Koi photo nahi mili", color = Color(0xFF6B7280)) }
                            } else {
                                LazyVerticalGrid(columns = GridCells.Fixed(2), contentPadding = PaddingValues(12.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxSize()) {
                                    items(folders) { folder ->
                                        FolderCard(folder = folder, onClick = {
                                            vm.openFolder(context, folder)
                                            screen = Screen.FolderDetail(folder)
                                        })
                                    }
                                }
                            }
                        } else if (screen is Screen.FolderDetail) {
                            if (currentPhotos.isEmpty() && !isLoading) {
                                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Text("Is folder me koi photo nahi hai", color = Color(0xFF6B7280)) }
                            } else {
                                PhotoGrid(
                                    photos = currentPhotos,
                                    selectedIds = selectedIds,
                                    selectionMode = selectionMode,
                                    onPhotoClick = { photo, idx ->
                                        viewerIndex = idx
                                        screen = Screen.Viewer(idx)
                                    },
                                    onPhotoLongPress = { photo ->
                                        Feedback.longPressTick(context)
                                        vm.enterSelection(photo)
                                    },
                                    onPhotoToggleSelect = { photo ->
                                        Feedback.selectTick(context)
                                        vm.toggleSelect(photo)
                                    }
                                )
                            }
                        }
                    }
                }

                if (showDeleteDialog) {
                    AlertDialog(
                        onDismissRequest = { showDeleteDialog = false },
                        title = { Text("Photos delete karein?") },
                        text = { Text("${selectedIds.size} photos permanently delete ho jayengi. Ye action undo nahi hoga.") },
                        confirmButton = {
                            TextButton(onClick = {
                                showDeleteDialog = false
                                val toDelete = currentPhotos.filter { selectedIds.contains(it.id) }
                                deletePhotos(toDelete) {}
                            }) { Text("Delete", color = Color.Red) }
                        },
                        dismissButton = {
                            TextButton(onClick = { showDeleteDialog = false }) { Text("Cancel") }
                        }
                    )
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (hasPermission()) vm.loadFolders(this)
    }
}
