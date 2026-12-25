package com.unbound.generated.data

import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import com.unbound.generated.model.PhotoFolder
import com.unbound.generated.model.PhotoItem
import com.unbound.generated.model.folderKindFor
import com.unbound.generated.model.prettyFolderName
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

object MediaRepository {

    suspend fun loadFolders(context: Context): List<PhotoFolder> = withContext(Dispatchers.IO) {
        val photos = loadAllPhotos(context)
        val grouped = photos.groupBy { it.bucketName }
        grouped.map { (bucket, list) ->
            val sorted = list.sortedByDescending { it.dateAdded }
            val kind = folderKindFor(bucket)
            PhotoFolder(
                bucketId = bucket,
                displayName = prettyFolderName(bucket, kind),
                kind = kind,
                count = list.size,
                coverUri = sorted.firstOrNull()?.uri,
                firstPhoto = sorted.firstOrNull()
            )
        }.sortedWith(
            compareByDescending<PhotoFolder> {
                when (it.kind) {
                    com.unbound.generated.model.FolderKind.WHATSAPP -> 100
                    com.unbound.generated.model.FolderKind.CAMERA -> 99
                    else -> 0
                }
            }.thenByDescending { it.count }
        )
    }

    suspend fun loadPhotosForFolder(context: Context, bucketName: String): List<PhotoItem> = withContext(Dispatchers.IO) {
        loadAllPhotos(context).filter { it.bucketName == bucketName }
            .sortedByDescending { it.dateAdded }
    }

    suspend fun loadAllPhotos(context: Context): List<PhotoItem> = withContext(Dispatchers.IO) {
        val result = mutableListOf<PhotoItem>()
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }
        val projection = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
            MediaStore.Images.Media.DATE_ADDED,
            MediaStore.Images.Media.DATE_MODIFIED,
            MediaStore.Images.Media.SIZE,
            MediaStore.Images.Media.WIDTH,
            MediaStore.Images.Media.HEIGHT
        )
        val sort = "${MediaStore.Images.Media.DATE_ADDED} DESC"
        context.contentResolver.query(collection, projection, null, null, sort)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DISPLAY_NAME)
            val bucketCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
            val addedCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_ADDED)
            val modCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_MODIFIED)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.SIZE)
            val wCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.WIDTH)
            val hCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.HEIGHT)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val uri: Uri = ContentUris.withAppendedId(collection, id)
                result.add(
                    PhotoItem(
                        id = id,
                        uri = uri,
                        displayName = cursor.getString(nameCol) ?: "Photo",
                        bucketName = cursor.getString(bucketCol) ?: "Photos",
                        dateAdded = cursor.getLong(addedCol),
                        dateModified = cursor.getLong(modCol),
                        size = cursor.getLong(sizeCol),
                        width = try { cursor.getInt(wCol) } catch (e: Exception) { 0 },
                        height = try { cursor.getInt(hCol) } catch (e: Exception) { 0 }
                    )
                )
            }
        }
        result
    }
}
