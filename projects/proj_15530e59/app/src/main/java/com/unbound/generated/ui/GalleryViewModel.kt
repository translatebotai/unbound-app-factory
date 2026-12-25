package com.unbound.generated.ui

import android.app.Application
import android.content.Context
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.unbound.generated.data.MediaRepository
import com.unbound.generated.model.PhotoFolder
import com.unbound.generated.model.PhotoItem
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class GalleryViewModel(app: Application) : AndroidViewModel(app) {
    private val _folders = MutableStateFlow<List<PhotoFolder>>(emptyList())
    val folders: StateFlow<List<PhotoFolder>> = _folders.asStateFlow()

    private val _currentPhotos = MutableStateFlow<List<PhotoItem>>(emptyList())
    val currentPhotos: StateFlow<List<PhotoItem>> = _currentPhotos.asStateFlow()

    private val _isLoading = MutableStateFlow(false)
    val isLoading: StateFlow<Boolean> = _isLoading.asStateFlow()

    private val _currentFolder = MutableStateFlow<PhotoFolder?>(null)
    val currentFolder: StateFlow<PhotoFolder?> = _currentFolder.asStateFlow()

    // Selection
    private val _selectedIds = MutableStateFlow<Set<Long>>(emptySet())
    val selectedIds: StateFlow<Set<Long>> = _selectedIds.asStateFlow()

    private val _selectionMode = MutableStateFlow(false)
    val selectionMode: StateFlow<Boolean> = _selectionMode.asStateFlow()

    fun loadFolders(context: Context) {
        viewModelScope.launch {
            _isLoading.value = true
            try { _folders.value = MediaRepository.loadFolders(context) } catch (e: Exception) { }
            _isLoading.value = false
        }
    }

    fun openFolder(context: Context, folder: PhotoFolder) {
        _currentFolder.value = folder
        clearSelection()
        viewModelScope.launch {
            _isLoading.value = true
            try { _currentPhotos.value = MediaRepository.loadPhotosForFolder(context, folder.bucketId) } catch (e: Exception) { }
            _isLoading.value = false
        }
    }

    fun refreshCurrent(context: Context) {
        val f = _currentFolder.value
        if (f != null) openFolder(context, f) else loadFolders(context)
    }

    // --- Selection logic ---
    fun enterSelection(photo: PhotoItem) {
        _selectionMode.value = true
        _selectedIds.value = setOf(photo.id)
    }
    fun toggleSelect(photo: PhotoItem) {
        val cur = _selectedIds.value.toMutableSet()
        if (cur.contains(photo.id)) cur.remove(photo.id) else cur.add(photo.id)
        _selectedIds.value = cur
        if (cur.isEmpty()) _selectionMode.value = false
    }
    fun selectAll() {
        _selectedIds.value = _currentPhotos.value.map { it.id }.toSet()
        if (_currentPhotos.value.isNotEmpty()) _selectionMode.value = true
    }
    fun clearSelection() {
        _selectedIds.value = emptySet()
        _selectionMode.value = false
    }
    fun removeDeleted(ids: Set<Long>) {
        _currentPhotos.value = _currentPhotos.value.filterNot { ids.contains(it.id) }
        clearSelection()
        viewModelScope.launch {
            try { _folders.value = MediaRepository.loadFolders(getApplication()) } catch (e: Exception) {}
        }
    }
}
