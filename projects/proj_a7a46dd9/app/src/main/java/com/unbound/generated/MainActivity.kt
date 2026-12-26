private fun saveBitmap(context: Context, bitmap: Bitmap): Uri {
    val file = java.io.File(
        context.cacheDir,
        "camera_${System.currentTimeMillis()}.jpg"
    )

    file.outputStream().use {
        bitmap.compress(Bitmap.CompressFormat.JPEG, 85, it)
    }

    return androidx.core.content.FileProvider.getUriForFile(
        context,
        "${context.packageName}.fileprovider",
        file
    )
}