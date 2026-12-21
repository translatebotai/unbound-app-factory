package com.unboundforge.goldledger.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import com.unboundforge.goldledger.data.EntryCategory
import com.unboundforge.goldledger.data.EntryType
import com.unboundforge.goldledger.data.FilterTab
import com.unboundforge.goldledger.data.LedgerEntry
import com.unboundforge.goldledger.data.LedgerRepository
import com.unboundforge.goldledger.data.LedgerUiState
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

class LedgerViewModel(application: Application) : AndroidViewModel(application) {

    private val repository = LedgerRepository(application.applicationContext)

    private val _uiState = MutableStateFlow(
        LedgerUiState(entries = repository.loadEntries())
    )
    val uiState: StateFlow<LedgerUiState> = _uiState.asStateFlow()

    private var lastDeletedEntry: LedgerEntry? = null
    private var lastDeletedIndex: Int = -1

    fun onSearchQueryChange(query: String) {
        _uiState.update { it.copy(searchQuery = query) }
    }

    fun onTabSelected(tab: FilterTab) {
        _uiState.update { it.copy(selectedTab = tab) }
    }

    fun openAddDialog() {
        _uiState.update { it.copy(isAddDialogOpen = true) }
    }

    fun closeAddDialog() {
        _uiState.update { it.copy(isAddDialogOpen = false) }
    }

    fun addEntry(
        type: EntryType,
        amount: Double,
        title: String,
        category: EntryCategory
    ) {
        val cleanTitle = title.trim().ifBlank {
            when (type) {
                EntryType.INCOME -> "Income Received"
                EntryType.EXPENSE -> category.label
                EntryType.UDHAAR -> "Udhaar Given"
            }
        }
        val newEntry = LedgerEntry(
            type = type,
            amount = amount,
            title = cleanTitle,
            category = category,
            timestampMillis = System.currentTimeMillis()
        )
        _uiState.update { state ->
            val updated = listOf(newEntry) + state.entries
            repository.saveEntries(updated)
            state.copy(
                entries = updated,
                isAddDialogOpen = false
            )
        }
    }

    fun deleteEntry(entry: LedgerEntry) {
        val current = _uiState.value.entries
        val index = current.indexOfFirst { it.id == entry.id }
        if (index == -1) return

        lastDeletedEntry = entry
        lastDeletedIndex = index

        _uiState.update { state ->
            val updated = state.entries.filterNot { it.id == entry.id }
            repository.saveEntries(updated)
            state.copy(entries = updated)
        }
    }

    fun undoLastDelete() {
        val entry = lastDeletedEntry ?: return
        val index = lastDeletedIndex
        lastDeletedEntry = null
        lastDeletedIndex = -1

        _uiState.update { state ->
            if (state.entries.any { it.id == entry.id }) return@update state
            val mutable = state.entries.toMutableList()
            val safeIndex = index.coerceIn(0, mutable.size)
            mutable.add(safeIndex, entry)
            val restored = mutable.sortedByDescending { it.timestampMillis }
            repository.saveEntries(restored)
            state.copy(entries = restored)
        }
    }
}