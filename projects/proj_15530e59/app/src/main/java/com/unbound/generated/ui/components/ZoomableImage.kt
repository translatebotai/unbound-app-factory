package com.unbound.generated.ui.components

import android.net.Uri
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import coil.compose.AsyncImage

@Composable
fun ZoomableImage(
    uri: Uri,
    isActive: Boolean,
    onZoomChanged: (Boolean) -> Unit,
    modifier: Modifier = Modifier
) {
    var targetScale by remember { mutableStateOf(1f) }
    val animatedScale by animateFloatAsState(targetValue = targetScale, label = "zoom")
    var offset by remember { mutableStateOf(Offset.Zero) }
    var baseScale by remember { mutableStateOf(1f) }

    // Reset when photo changes
    LaunchedEffect(uri) {
        targetScale = 1f; offset = Offset.Zero; baseScale = 1f; onZoomChanged(false)
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .pointerInput(uri) {
                detectTapGestures(
                    onDoubleTap = {
                        if (targetScale > 1.2f) {
                            targetScale = 1f; offset = Offset.Zero; onZoomChanged(false)
                        } else {
                            targetScale = 2.5f; onZoomChanged(true)
                        }
                    }
                )
            }
            .pointerInput(uri) {
                detectTransformGestures { _, pan, zoom, _ ->
                    if (isActive) {
                        val newScale = (baseScale * zoom).coerceIn(1f, 4f)
                        baseScale = newScale
                        targetScale = newScale
                        if (newScale <= 1.01f) {
                            offset = Offset.Zero; onZoomChanged(false)
                        } else {
                            offset += pan
                            offset = Offset(
                                offset.x.coerceIn(-600f, 600f),
                                offset.y.coerceIn(-600f, 600f)
                            )
                            onZoomChanged(true)
                        }
                    }
                }
            }
    ) {
        AsyncImage(
            model = uri,
            contentDescription = null,
            contentScale = ContentScale.Fit,
            modifier = Modifier
                .fillMaxSize()
                .graphicsLayer(
                    scaleX = animatedScale,
                    scaleY = animatedScale,
                    translationX = offset.x,
                    translationY = offset.y
                )
        )
    }
}
