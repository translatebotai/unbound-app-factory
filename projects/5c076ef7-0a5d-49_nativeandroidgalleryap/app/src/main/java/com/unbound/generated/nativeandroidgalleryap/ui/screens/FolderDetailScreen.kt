package com.unbound.generated.nativeandroidgalleryap.ui.screens

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.CheckBox
import androidx.compose.material.icons.filled.CheckBoxOutlineBlank
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.SelectAll
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.unbound.generated.nativeandroidgalleryap.data.MediaRepository
import com.unbound.generated.nativeandroidgalleryap.model.FolderGroup
import com.unbound.generated.nativeandroidgalleryap.model.PhotoItem
import com.unbound.generated.nativeandroidgalleryap.triggerVibration
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FolderDetailScreen(
    folder: FolderGroup,
    onBack: () -> Unit,
    onPhotoClick: (PhotoItem) -> Unit,
    mediaRepository: MediaRepository,
    onPhotosDeleted: () -> Unit,
    onRequestDeleteIntent: (android.content.IntentSender) -> Unit
) {
    val context = LocalContext.current
    val coroutineScope = rememberCoroutineScope()

    var selectionMode by remember { mutableStateOf(false) }
    var selectedPhotoIds = remember { mutableStateOf(setOf<Long>()) }

    val photos = folder.photos

    // Handle selection toggle
    fun toggleSelection(photo: PhotoItem) {
        val currentSet = selectedPhotoIds.value.toMutableSet()
        if (currentSet.contains(photo.id)) {
            currentSet.remove(photo.id)
        } else {
            currentSet.add(photo.id)
        }
        selectedPhotoIds.value = currentSet
        if (currentSet.isEmpty()) {
            selectionMode = false
        }
    }

    fun enterSelectionMode(photo: PhotoItem) {
        selectionMode = true
        selectedPhotoIds.value = setOf(photo.id)
        triggerVibration(context)
    }

    Scaffold(
        topBar = {
            if (selectionMode) {
                TopAppBar(
                    title = { Text("${selectedPhotoIds.value.size} selected") },
                    navigationIcon = {
                        IconButton(onClick = {
                            selectionMode = false
                            selectedPhotoIds.value = emptySet()
                        }) {
                            Icon(Icons.Default.ArrowBack, contentDescription = "Cancel")
                        }
                    },
                    actions = {
                        // Select All
                        IconButton(onClick = {
                            selectedPhotoIds.value = photos.map { it.id }.toSet()
                        }) {
                            Icon(Icons.Default.SelectAll, contentDescription = "Select All")
                        }
                        // Delete
                        IconButton(onClick = {
                            coroutineScope.launch {
                                val urisToDelete = photos
                                    .filter { selectedPhotoIds.value.contains(it.id) }
                                    .map { it.uri }
                                val intentSender = mediaRepository.deletePhotos(urisToDelete)
                                if (intentSender != null) {
                                    onRequestDeleteIntent(intentSender)
                                } else {
                                    onPhotosDeleted()
                                }
                                selectionMode = false
                                selectedPhotoIds.value = emptySet()
                            }
                        }) {
                            Icon(Icons.Default.Delete, contentDescription = "Delete")
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = MaterialTheme.colorScheme.surfaceVariant,
                        titleContentColor = MaterialTheme.colorScheme.onSurface
                    )
                )
            } else {
                TopAppBar(
                    title = { Text(folder.folderName) },
                    navigationIcon = {
                        IconButton(onClick = onBack) {
                            Icon(Icons.Default.ArrowBack, contentDescription = "Back")
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = MaterialTheme.colorScheme.surface,
                        titleContentColor = MaterialTheme.colorScheme.onSurface
                    )
                )
            }
        }
    ) { padding ->
        if (photos.isEmpty()) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "No photos in this folder",
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        } else {
            LazyVerticalGrid(
                columns = GridCells.Fixed(3),
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding),
                contentPadding = PaddingValues(4.dp),
                horizontalArrangement = Arrangement.spacedBy(4.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                items(
                    items = photos,
                    key = { it.id }
                ) { photo ->
                    val isSelected = selectedPhotoIds.value.contains(photo.id)
                    PhotoGridItem(
                        photo = photo,
                        isSelected = isSelected,
                        selectionMode = selectionMode,
                        onClick = {
                            if (selectionMode) {
                                toggleSelection(photo)
                            } else {
                                onPhotoClick(photo)
                            }
                        },
                        onLongClick = {
                            if (!selectionMode) {
                                enterSelectionMode(photo)
                            }
                        }
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun PhotoGridItem(
    photo: PhotoItem,
    isSelected: Boolean,
    selectionMode: Boolean,
    onClick: () -> Unit,
    onLongClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .aspectRatio(1f)
            .clip(RoundedCornerShape(4.dp))
            .background(MaterialTheme.colorScheme.surfaceVariant)
            .combinedClickable(
                onClick = onClick,
                onLongClick = onLongClick
            )
    ) {
        AsyncImage(
            model = photo.uri,
            contentDescription = photo.name,
            modifier = Modifier.fillMaxSize(),
            contentScale = ContentScale.Crop
        )

        if (selectionMode) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(if (isSelected) MaterialTheme.colorScheme.primary.copy(alpha = 0.35f) else Color.Transparent)
            ) {
                Icon(
                    imageVector = if (isSelected) Icons.Default.CheckBox else Icons.Default.CheckBoxOutlineBlank,
                    contentDescription = null,
                    tint = if (isSelected) MaterialTheme.colorScheme.primary else Color.White,
                    modifier = Modifier
                        .padding(6.dp)
                        .align(Alignment.TopEnd)
                        .size(24.dp)
                )
            }
        }
    }
}
