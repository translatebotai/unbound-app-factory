package com.goldledger.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarDuration
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.SnackbarResult
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.goldledger.app.data.LedgerStorage
import com.goldledger.app.model.EntryType
import com.goldledger.app.model.FilterTab
import com.goldledger.app.model.LedgerEntry
import com.goldledger.app.ui.components.AddEntryDialog
import com.goldledger.app.ui.components.BalanceCard
import com.goldledger.app.ui.components.SwipeableEntryRow
import com.goldledger.app.ui.theme.GoldColors
import kotlinx.coroutines.launch

@Composable
fun GoldLedgerScreen(storage: LedgerStorage) {
    var entries by remember { mutableStateOf(storage.loadEntries()) }
    var searchQuery by remember { mutableStateOf("") }
    var selectedTab by remember { mutableStateOf(FilterTab.ALL) }
    var showAddDialog by remember { mutableStateOf(false) }

    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    fun updateEntries(updated: List<LedgerEntry>) {
        val sorted = updated.sortedByDescending { it.timestampMillis }
        entries = sorted
        storage.saveEntries(sorted)
    }

    val totalIncome = remember(entries) {
        entries.filter { it.type == EntryType.INCOME }.sumOf { it.amount }
    }
    val totalExpense = remember(entries) {
        entries.filter { it.type == EntryType.EXPENSE }.sumOf { it.amount }
    }
    val pendingUdhaar = remember(entries) {
        entries.filter { it.type == EntryType.UDHAAR && !it.isSettled }.sumOf { it.amount }
    }
    val totalBalance = remember(totalIncome, totalExpense, pendingUdhaar) {
        totalIncome - totalExpense - pendingUdhaar
    }

    val filteredEntries = remember(entries, selectedTab, searchQuery) {
        val query = searchQuery.trim()
        entries.filter { entry ->
            val matchesTab = when (selectedTab) {
                FilterTab.ALL -> true
                FilterTab.INCOME -> entry.type == EntryType.INCOME
                FilterTab.EXPENSE -> entry.type == EntryType.EXPENSE
                FilterTab.UDHAAR -> entry.type == EntryType.UDHAAR
            }
            val matchesQuery = query.isEmpty() ||
                entry.title.contains(query, ignoreCase = true) ||
                entry.category.contains(query, ignoreCase = true)
            matchesTab && matchesQuery
        }
    }

    Scaffold(
        containerColor = GoldColors.AmoledBlack,
        snackbarHost = {
            SnackbarHost(hostState = snackbarHostState) { data ->
                Snackbar(
                    snackbarData = data,
                    containerColor = GoldColors.ElevatedCard,
                    contentColor = GoldColors.TextPrimary,
                    actionColor = GoldColors.GoldBright,
                    shape = RoundedCornerShape(14.dp)
                )
            }
        },
        floatingActionButton = {
            FloatingActionButton(
                onClick = { showAddDialog = true },
                containerColor = GoldColors.GoldPrimary,
                contentColor = GoldColors.AmoledBlack,
                shape = CircleShape,
                modifier = Modifier
                    .size(58.dp)
                    .border(1.dp, GoldColors.GoldBright.copy(alpha = 0.6f), CircleShape)
            ) {
                Icon(
                    imageVector = Icons.Rounded.Add,
                    contentDescription = "Add Entry",
                    modifier = Modifier.size(28.dp)
                )
            }
        }
    ) { innerPadding ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .background(GoldColors.AmoledBlack)
                .padding(innerPadding),
            contentPadding = PaddingValues(
                start = 16.dp,
                end = 16.dp,
                top = 12.dp,
                bottom = 96.dp
            ),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item(key = "header") {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 4.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(42.dp)
                            .clip(RoundedCornerShape(13.dp))
                            .background(GoldColors.GoldPrimary.copy(alpha = 0.14f))
                            .border(0.9.dp, GoldColors.BorderGold, RoundedCornerShape(13.dp)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.AccountBalanceWallet,
                            contentDescription = "Gold Ledger",
                            tint = GoldColors.GoldBright,
                            modifier = Modifier.size(22.dp)
                        )
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text(
                            text = "Gold Ledger",
                            color = GoldColors.TextPrimary,
                            fontSize = 22.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = "Income, Expenses & Udhaar",
                            color = GoldColors.TextSecondary,
                            fontSize = 12.sp
                        )
                    }
                }
            }

            item(key = "balance_card") {
                BalanceCard(
                    totalBalance = totalBalance,
                    totalIncome = totalIncome,
                    totalExpense = totalExpense,
                    pendingUdhaar = pendingUdhaar
                )
            }

            item(key = "search_bar") {
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    placeholder = { Text("Search by title or category") },
                    leadingIcon = {
                        Icon(
                            imageVector = Icons.Rounded.Search,
                            contentDescription = "Search",
                            tint = GoldColors.TextSecondary,
                            modifier = Modifier.size(20.dp)
                        )
                    },
                    trailingIcon = {
                        if (searchQuery.isNotEmpty()) {
                            IconButton(onClick = { searchQuery = "" }) {
                                Icon(
                                    imageVector = Icons.Rounded.Close,
                                    contentDescription = "Clear search",
                                    tint = GoldColors.TextSecondary,
                                    modifier = Modifier.size(18.dp)
                                )
                            }
                        }
                    },
                    singleLine = true,
                    shape = RoundedCornerShape(16.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = GoldColors.GoldPrimary,
                        unfocusedBorderColor = GoldColors.BorderSubtle,
                        focusedContainerColor = GoldColors.CharcoalCard,
                        unfocusedContainerColor = GoldColors.CharcoalCard,
                        focusedTextColor = GoldColors.TextPrimary,
                        unfocusedTextColor = GoldColors.TextPrimary,
                        focusedPlaceholderColor = GoldColors.TextTertiary,
                        unfocusedPlaceholderColor = GoldColors.TextTertiary,
                        cursorColor = GoldColors.GoldBright
                    ),
                    modifier = Modifier.fillMaxWidth()
                )
            }

            item(key = "filter_tabs") {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FilterTab.entries.forEach { tab ->
                        val isSelected = tab == selectedTab
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(50))
                                .background(
                                    if (isSelected) {
                                        GoldColors.GoldPrimary.copy(alpha = 0.2f)
                                    } else {
                                        GoldColors.CharcoalCard
                                    }
                                )
                                .border(
                                    width = 0.8.dp,
                                    color = if (isSelected) {
                                        GoldColors.GoldPrimary
                                    } else {
                                        GoldColors.BorderSubtle
                                    },
                                    shape = RoundedCornerShape(50)
                                )
                                .clickable { selectedTab = tab }
                                .padding(vertical = 9.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = tab.label,
                                color = if (isSelected) {
                                    GoldColors.GoldBright
                                } else {
                                    GoldColors.TextSecondary
                                },
                                fontSize = 12.sp,
                                fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium,
                                maxLines = 1
                            )
                        }
                    }
                }
            }

            item(key = "section_header") {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 4.dp, horizontal = 2.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "TRANSACTIONS",
                        color = GoldColors.TextSecondary,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold,
                        letterSpacing = 1.3.sp
                    )
                    Text(
                        text = "${filteredEntries.size} ${if (filteredEntries.size == 1) "entry" else "entries"}",
                        color = GoldColors.TextTertiary,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Medium
                    )
                }
            }

            if (filteredEntries.isEmpty()) {
                item(key = "empty_state") {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(20.dp))
                            .background(GoldColors.CharcoalCard)
                            .border(0.8.dp, GoldColors.BorderSubtle, RoundedCornerShape(20.dp))
                            .padding(horizontal = 24.dp, vertical = 36.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Box(
                            modifier = Modifier
                                .size(54.dp)
                                .clip(CircleShape)
                                .background(GoldColors.GoldPrimary.copy(alpha = 0.1f))
                                .border(0.7.dp, GoldColors.BorderGold, CircleShape),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.AccountBalanceWallet,
                                contentDescription = null,
                                tint = GoldColors.GoldPrimary,
                                modifier = Modifier.size(26.dp)
                            )
                        }
                        Spacer(modifier = Modifier.height(14.dp))
                        Text(
                            text = "No entries found",
                            color = GoldColors.TextPrimary,
                            fontSize = 16.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                        Spacer(modifier = Modifier.height(6.dp))
                        Text(
                            text = if (searchQuery.isNotBlank()) {
                                "Try clearing your search or switching tabs."
                            } else {
                                "Tap + to add your first income, expense, or udhaar entry."
                            },
                            color = GoldColors.TextSecondary,
                            fontSize = 13.sp,
                            textAlign = TextAlign.Center
                        )
                    }
                }
            } else {
                items(
                    items = filteredEntries,
                    key = { it.id }
                ) { entry ->
                    SwipeableEntryRow(
                        entry = entry,
                        onDelete = {
                            updateEntries(entries.filterNot { it.id == entry.id })
                            scope.launch {
                                val result = snackbarHostState.showSnackbar(
                                    message = "Entry deleted",
                                    actionLabel = "Undo",
                                    duration = SnackbarDuration.Short
                                )
                                if (result == SnackbarResult.ActionPerformed) {
                                    updateEntries(entries + entry)
                                }
                            }
                        },
                        onToggleSettled = {
                            val updated = entries.map { existing ->
                                if (existing.id == entry.id) {
                                    existing.copy(isSettled = !existing.isSettled)
                                } else {
                                    existing
                                }
                            }
                            updateEntries(updated)
                        }
                    )
                }
            }
        }
    }

    if (showAddDialog) {
        AddEntryDialog(
            onDismiss = { showAddDialog = false },
            onAdd = { newEntry ->
                updateEntries(entries + newEntry)
                showAddDialog = false
            }
        )
    }
}