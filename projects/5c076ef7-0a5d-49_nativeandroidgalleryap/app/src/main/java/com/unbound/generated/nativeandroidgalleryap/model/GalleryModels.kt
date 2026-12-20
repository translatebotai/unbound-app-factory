package com.unbound.generated.nativeandroidgalleryap.model

import android.net.Uri

data class PhotoItem(
    val id: Long,
    val uri: Uri,
    val name: String,
    val dateAdded: Long,
    val size: Long,
    val mimeType: String
)

data class FolderGroup(
    val bucketId: String,
    val folderName: String,
    val bucketPath: String,
    val photos: List<PhotoItem>
) {
    val coverPhoto: PhotoItem? get() = photos.maxByOrNull { it.dateAdded }
    val count: Int get() = photos.size
}
