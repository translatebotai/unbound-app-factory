package com.unbound.generated.ui.components

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.unbound.generated.model.PhotoItem
import java.text.SimpleDateFormat
import java.util.*

@OptIn(ExperimentalFoundationApi::class, ExperimentalMaterial3Api::class)
@Composable
fun PhotoViewer(
    photos: List<PhotoItem>,
    initialIndex: Int,
    onBack: () -> Unit,
    onDeleteCurrent: (PhotoItem) -> Unit,
    onShareCurrent: (PhotoItem) -> Unit
) {
    val pagerState = rememberPagerState(initialPage = initialIndex.coerceIn(0, (photos.size - 1).coerceAtLeast(0))) { photos.size }
    var isZoomed by remember { mutableStateOf(false) }
    val current = photos.getOrNull(pagerState.currentPage)

    Column(Modifier.fillMaxSize().background(Color.Black)) {
        TopAppBar(
            title = { Text("${pagerState.currentPage + 1} / ${photos.size}", color = Color.White) },
            navigationIcon = {
                IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, null, tint = Color.White) }
            },
            actions = {
                IconButton(onClick = { current?.let { onShareCurrent(it) } }) { Icon(Icons.Default.Share, null, tint = Color.White) }
                IconButton(onClick = { current?.let { onDeleteCurrent(it) } }) { Icon(Icons.Default.Delete, null, tint = Color.White) }
            },
            colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.Black)
        )
        HorizontalPager(
            state = pagerState,
            userScrollEnabled = !isZoomed,
            modifier = Modifier.weight(1f).fillMaxWidth()
        ) { page ->
            val photo = photos[page]
            ZoomableImage(
                uri = photo.uri,
                isActive = page == pagerState.currentPage,
                onZoomChanged = { z -> if (page == pagerState.currentPage) isZoomed = z }
            )
        }
        // Bottom info
        if (current != null) {
            Column(Modifier.fillMaxWidth().background(Color.Black).padding(16.dp)) {
                Text(current.displayName, color = Color.White, style = MaterialTheme.typography.bodyMedium)
                val date = SimpleDateFormat("dd MMM yyyy, hh:mm a", Locale.getDefault()).format(Date(current.dateAdded * 1000L))
                Text(date, color = Color(0xFFAAAAAA), style = MaterialTheme.typography.bodySmall)
                Text("Double tap = Zoom  •  Pinch = Zoom In/Out  •  Swipe = Next / Prev", color = Color(0xFF888888), style = MaterialTheme.typography.labelSmall)
            }
        }
    }
}
