package com.unbound.generated.ui.components

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.unbound.generated.model.PhotoItem

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun PhotoGrid(
    photos: List<PhotoItem>,
    selectedIds: Set<Long>,
    selectionMode: Boolean,
    onPhotoClick: (PhotoItem, Int) -> Unit,
    onPhotoLongPress: (PhotoItem) -> Unit,
    onPhotoToggleSelect: (PhotoItem) -> Unit
) {
    LazyVerticalGrid(
        columns = GridCells.Fixed(3),
        contentPadding = PaddingValues(2.dp),
        modifier = Modifier.fillMaxSize()
    ) {
        items(photos, key = { it.id }) { photo ->
            val isSelected = selectedIds.contains(photo.id)
            Box(
                modifier = Modifier
                    .aspectRatio(1f)
                    .padding(1.dp)
                    .clip(androidx.compose.foundation.shape.RoundedCornerShape(4.dp))
                    .combinedClickable(
                        onClick = {
                            if (selectionMode) onPhotoToggleSelect(photo) else onPhotoClick(photo, photos.indexOf(photo))
                        },
                        onLongClick = { onPhotoLongPress(photo) }
                    )
                    .background(Color(0xFFF0F0F0)
                )
            ) {
                AsyncImage(
                    model = photo.uri,
                    contentDescription = photo.displayName,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize()
                )
                if (isSelected) {
                    Box(Modifier.fillMaxSize().background(Color(0x66111111)), contentAlignment = Alignment.TopEnd) {
                        Icon(
                            Icons.Default.CheckCircle,
                            contentDescription = null,
                            tint = Color(0xFF25D366),
                            modifier = Modifier.padding(6.dp).size(26.dp).background(Color.White, CircleShape)
                        )
                    }
                    Box(Modifier.fillMaxSize().background(Color.Transparent).padding(2.dp)) {
                        // Blue border effect via outer box - handled by background overlay
                    }
                }
            }
        }
    }
}
