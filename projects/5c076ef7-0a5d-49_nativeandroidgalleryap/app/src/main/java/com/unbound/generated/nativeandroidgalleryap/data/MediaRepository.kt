package com.unbound.generated.nativeandroidgalleryap.data

import android.content.ContentUris
import android.content.Context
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
                        mimeType = mimeType
                    )
                )
            }
        }

        val grouped = photoList.groupBy { photo ->
            // Re-group or associate with bucket based on parent directory name for better precision
            // Here we group by bucket name
            photo
        }

        // To properly group by folder name:
        val folderMap = mutableMapOf<String, MutableList<PhotoItem>>()
        
        // Let's re-query or iterate with accurate folder extraction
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

                val folderName = if (!dataPath.isNullOrBlank()) {
                    File(dataPath).parentFile?.name?.takeIf { it.isNotBlank() } 
                        ?: cursor.getString(bucketNameCol) 
                        ?: "Photos"
                } else {
                    cursor.getString(bucketNameCol) ?: "Photos"
                }

                val contentUri = ContentUris.withAppendedId(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                    id
                )

                val item = PhotoItem(id, contentUri, name, dateAdded, size, mimeType)
                folderMap.getOrPut(folderName) { mutableListOf() }.add(item)
            }
        }

        folderMap.map { (folderName, photos) ->
            FolderGroup(
                bucketId = folderName.hashCode().toString(),
                folderName = folderName,
                bucketPath = folderName,
                photos = photos.sortedByDescending { it.dateAdded }
            )
        }.sortedByDescending { it.photos.maxOfOrNull { p -> p.dateAdded } ?: 0L }
    }
}
