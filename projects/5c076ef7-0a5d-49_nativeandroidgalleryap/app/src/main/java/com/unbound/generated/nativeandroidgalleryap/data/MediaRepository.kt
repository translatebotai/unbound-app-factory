package com.unbound.generated.nativeandroidgalleryap.data

import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.Context
import android.content.IntentSender
import android.provider.MediaStore
import com.unbound.generated.nativeandroidgalleryap.model.FolderGroup
import com.unbound.generated.nativeandroidgalleryap.model.PhotoItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

class MediaRepository(private val context: Context) {

    suspend fun fetchMediaFolders(): List<FolderGroup> = withContext(Dispatchers.IO) {
        val photoList = mutableListOf<PhotoItem>()
        val projection = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.DATE_ADDED,
            MediaStore.Images.Media.SIZE,
            MediaStore.Images.Media.MIME_TYPE,
            MediaStore.Images.Media.BUCKET_ID,
            MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
            MediaStore.Images.Media.DATA
        )

        val sortOrder = "${MediaStore.Images.Media.DATE_ADDED} DESC"

        context.contentResolver.query(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            sortOrder
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DISPLAY_NAME)
            val dateCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_ADDED)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.SIZE)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.MIME_TYPE)
            val bucketIdCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.BUCKET_ID)
            val bucketNameCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
            val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATA)

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val name = cursor.getString(nameCol) ?: "Untitled"
                val dateAdded = cursor.getLong(dateCol)
                val size = cursor.getLong(sizeCol)
                val mimeType = cursor.getString(mimeCol) ?: "image/jpeg"
                val bucketId = cursor.getString(bucketIdCol) ?: "0"
                val dataPath = cursor.getString(dataCol)
                
                var bucketName = cursor.getString(bucketNameCol)
                if (bucketName.isNullOrBlank() && !dataPath.isNullOrBlank()) {
                    bucketName = File(dataPath).parentFile?.name ?: "Camera"
                }
                if (bucketName.isNullOrBlank()) {
                    bucketName = "Other Photos"
                }

                val contentUri = ContentUris.withAppendedId(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                    id
                )

                photoList.add(
                    PhotoItem(
                        id = id,
                        uri = contentUri,
                        name = name,
                        dateAdded = dateAdded,
                        size = size,
                        mimeType = mimeType,
                        bucketId = bucketId,
                        bucketName = bucketName
                    )
                )
            }
        }

        // Group by bucketId
        val groupedMap = photoList.groupBy { it.bucketId }
        val folders = mutableListOf<FolderGroup>()

        for ((bucketId, photos) in groupedMap) {
            val firstPhoto = photos.firstOrNull()
            val folderName = firstPhoto?.bucketName ?: "Folder"
            val bucketPath = if (!firstPhoto?.uri.toString().isNullOrBlank()) {
                try {
                    File(firstPhoto?.uri.toString()).parent ?: folderName
                } catch (e: Exception) {
                    folderName
                }
            } else {
                folderName
            }

            folders.add(
                FolderGroup(
                    bucketId = bucketId,
                    folderName = folderName,
                    bucketPath = bucketPath,
                    photos = photos.sortedByDescending { it.dateAdded }
                )
            )
        }

        // Sort folders placing WhatsApp, Camera, Downloads / Chrome at top
        folders.sortedWith(Comparator { f1, f2 ->
            val name1 = f1.folderName.lowercase()
            val name2 = f2.folderName.lowercase()
            val priority1 = getFolderPriority(name1)
            val priority2 = getFolderPriority(name2)
            if (priority1 != priority2) {
                priority2.compareTo(priority1)
            } else {
                f2.photos.size.compareTo(f1.photos.size)
            }
        })
    }

    private fun getFolderPriority(name: String): Int {
        return when {
            name.contains("camera") || name.contains("dcim") -> 100
            name.contains("whatsapp") -> 90
            name.contains("download") || name.contains("chrome") -> 80
            name.contains("telegram") -> 70
            name.contains("screenshot") -> 60
            else -> 10
        }
    }

    suspend fun deletePhotos(photoUris: List<android.net.Uri>): IntentSender? = withContext(Dispatchers.IO) {
        try {
            val uris = photoUris.map { it }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val pendingIntent = MediaStore.createDeleteRequest(context.contentResolver, uris)
                return@withContext pendingIntent.intentSender
            } else {
                // Below Android 11, delete directly
                for (uri in uris) {
                    context.contentResolver.delete(uri, null, null)
                }
                return@withContext null
            }
        } catch (securityException: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val recoverableSecurityException = securityException as? RecoverableSecurityException
                return@withContext recoverableSecurityException?.userAction?.actionIntent?.intentSender
            } else {
                throw securityException
            }
        }
    }
}
