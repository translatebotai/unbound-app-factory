package com.unbound.generated.model

import android.net.Uri

enum class FolderKind {
    WHATSAPP, CAMERA, DOWNLOAD, SCREENSHOT, INSTAGRAM, TELEGRAM, FACEBOOK, SNAPCHAT, OTHER
}

data class PhotoItem(
    val id: Long,
    val uri: Uri,
    val displayName: String,
    val bucketName: String,
    val dateAdded: Long,
    val dateModified: Long,
    val size: Long,
    val width: Int = 0,
    val height: Int = 0
)

data class PhotoFolder(
    val bucketId: String,
    val displayName: String,
    val kind: FolderKind,
    val count: Int,
    val coverUri: Uri?,
    val firstPhoto: PhotoItem?
)

fun folderKindFor(bucket: String): FolderKind {
    val b = bucket.lowercase()
    return when {
        "whatsapp" in b -> FolderKind.WHATSAPP
        "camera" in b || "dcim" in b -> FolderKind.CAMERA
        "download" in b -> FolderKind.DOWNLOAD
        "screenshot" in b -> FolderKind.SCREENSHOT
        "instagram" in b -> FolderKind.INSTAGRAM
        "telegram" in b -> FolderKind.TELEGRAM
        "facebook" in b -> FolderKind.FACEBOOK
        "snapchat" in b -> FolderKind.SNAPCHAT
        else -> FolderKind.OTHER
    }
}

fun prettyFolderName(bucket: String, kind: FolderKind): String {
    return when (kind) {
        FolderKind.WHATSAPP -> "WhatsApp"
        FolderKind.CAMERA -> "Camera"
        FolderKind.DOWNLOAD -> "Downloads"
        FolderKind.SCREENSHOT -> "Screenshots"
        FolderKind.INSTAGRAM -> "Instagram"
        FolderKind.TELEGRAM -> "Telegram"
        FolderKind.FACEBOOK -> "Facebook"
        FolderKind.SNAPCHAT -> "Snapchat"
        FolderKind.OTHER -> bucket.ifBlank { "Photos" }
    }
}
