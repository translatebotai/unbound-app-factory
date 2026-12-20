package com.unbound.generated.nativeandroidgalleryap.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Chat
import androidx.compose.material.icons.filled.Download
import androidx.compose.material.icons.filled.Folder
import androidx.compose.material.icons.filled.Image
import androidx.compose.material.icons.filled.Send
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.Web
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

object AppIconProvider {

    data class IconInfo(
        val icon: ImageVector,
        val backgroundColor: Color,
        val tintColor: Color
    )

    fun getFolderBranding(folderName: String): IconInfo {
        val lower = folderName.lowercase()
        return when {
            lower.contains("whatsapp") -> IconInfo(
                icon = Icons.Default.Chat,
                backgroundColor = Color(0xFF25D366),
                tintColor = Color.White
            )
            lower.contains("download") -> IconInfo(
                icon = Icons.Default.Download,
                backgroundColor = Color(0xFF4285F4),
                tintColor = Color.White
            )
            lower.contains("camera") || lower.contains("dcim") -> IconInfo(
                icon = Icons.Default.CameraAlt,
                backgroundColor = Color(0xFFEA4335),
                tintColor = Color.White
            )
            lower.contains("telegram") -> IconInfo(
                icon = Icons.Default.Send,
                backgroundColor = Color(0xFF229ED9),
                tintColor = Color.White
            )
            lower.contains("screenshot") -> IconInfo(
                icon = Icons.Default.Image,
                backgroundColor = Color(0xFFFBBC05),
                tintColor = Color.White
            )
            lower.contains("bluetooth") -> IconInfo(
                icon = Icons.Default.Share,
                backgroundColor = Color(0xFF0052D4),
                tintColor = Color.White
            )
            lower.contains("facebook") || lower.contains("messenger") -> IconInfo(
                icon = Icons.Default.Web,
                backgroundColor = Color(0xFF1877F2),
                tintColor = Color.White
            )
            else -> IconInfo(
                icon = Icons.Default.Folder,
                backgroundColor = Color(0xFF6B7280),
                tintColor = Color.White
            )
        }
    }
}

@Composable
fun FolderBrandBadge(
    folderName: String,
    size: Dp = 32.dp,
    modifier: Modifier = Modifier
) {
    val branding = AppIconProvider.getFolderBranding(folderName)
    Box(
        modifier = modifier
            .size(size)
            .clip(CircleShape)
            .background(branding.backgroundColor),
        contentAlignment = Alignment.Center
    ) {
        Icon(
            imageVector = branding.icon,
            contentDescription = folderName,
            tint = branding.tintColor,
            modifier = Modifier.size(size * 0.55f)
        )
    }
}
