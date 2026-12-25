package com.unbound.generated.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.unbound.generated.model.FolderKind
import com.unbound.generated.model.PhotoFolder

@Composable
fun FolderIconBadge(kind: FolderKind, size: Int = 64) {
    when (kind) {
        FolderKind.WHATSAPP -> {
            Box(
                modifier = Modifier.size(size.dp).clip(CircleShape).background(Color(0xFF25D366)),
                contentAlignment = Alignment.Center
            ) {
                // Big WhatsApp-style mark - W + phone glyph using text + icon
                Text("W", color = Color.White, fontSize = 30.sp, fontWeight = FontWeight.Black)
                Icon(Icons.Default.Phone, contentDescription = null, tint = Color.White, modifier = Modifier.size(14.dp).align(Alignment.BottomEnd).padding(end = 10.dp, bottom = 10.dp))
            }
        }
        FolderKind.CAMERA -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFE8E8E8)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.CameraAlt, null, tint = Color(0xFF111111), modifier = Modifier.size(32.dp))
        }
        FolderKind.DOWNLOAD -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFDBEAFE)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.Download, null, tint = Color(0xFF2563EB), modifier = Modifier.size(32.dp))
        }
        FolderKind.SCREENSHOT -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFF3E8FF)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.Crop, null, tint = Color(0xFF9333EA), modifier = Modifier.size(32.dp))
        }
        FolderKind.INSTAGRAM -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFFCE7F3)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.CameraAlt, null, tint = Color(0xFFDB2777), modifier = Modifier.size(32.dp))
        }
        FolderKind.TELEGRAM -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFDBEAFE)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.Send, null, tint = Color(0xFF0284C7), modifier = Modifier.size(32.dp))
        }
        FolderKind.FACEBOOK -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFDBEAFE)), contentAlignment = Alignment.Center) {
            Text("f", color = Color(0xFF1877F2), fontSize = 34.sp, fontWeight = FontWeight.Black)
        }
        FolderKind.SNAPCHAT -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFFEF08A)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.Face, null, tint = Color(0xFF111111), modifier = Modifier.size(32.dp))
        }
        FolderKind.OTHER -> Box(Modifier.size(size.dp).clip(CircleShape).background(Color(0xFFE5E7EB)), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.PhotoLibrary, null, tint = Color(0xFF111111), modifier = Modifier.size(32.dp))
        }
    }
}

@Composable
fun FolderCard(folder: PhotoFolder, onClick: () -> Unit) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .background(Color(0xFFF8F9FA))
            .clickable { onClick() }
            .padding(16.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Box(modifier = Modifier.size(108.dp)) {
            if (folder.coverUri != null) {
                AsyncImage(
                    model = folder.coverUri,
                    contentDescription = null,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.size(108.dp).clip(RoundedCornerShape(18.dp))
                )
                Box(modifier = Modifier.align(Alignment.BottomEnd).offset(x = 6.dp, y = 6.dp)) {
                    FolderIconBadge(folder.kind, 44)
                }
            } else {
                FolderIconBadge(folder.kind, 84)
            }
        }
        Spacer(Modifier.height(12.dp))
        Text(folder.displayName, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, color = Color(0xFF111111), maxLines = 1)
        Text("${folder.count} photos", fontSize = 13.sp, color = Color(0xFF6B7280))
    }
}
