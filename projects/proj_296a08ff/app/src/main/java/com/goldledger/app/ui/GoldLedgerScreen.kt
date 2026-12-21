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
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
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

    val filteredEntries = remember(entries, searchQuery, selectedTab) {
        val q = searchQuery.trim().lowercase()
        entries.filter { entry ->
            val matchesTab = when (selectedTab) {
                FilterTab.ALL -> true
                FilterTab.INCOME -> entry.type == EntryType.INCOME
                FilterTab.EXPENSE -> entry.type == EntryType.EXPENSE
                FilterTab.UDHAAR -> entry.type == EntryType.UDHAAR
            }
            val matchesQuery = q.isEmpty() ||
                entry.title.lowercase().contains(q) ||
                entry.category.lowercase().contains(q) ||
                entry.amount.toString().contains(q)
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
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.padding(horizontal = 4.dp)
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
                    .navigationBarsPadding()
                    .border(1.dp, GoldColors.GoldBright.copy(alpha = 0.7f), CircleShape)
            ) {
                Icon(
                    imageVector = Icons.Rounded.Add,
                    contentDescription = "Add Entry",
                    modifier = Modifier.size(28.dp)
                )
            }
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .background(GoldColors.AmoledBlack)
                .padding(innerPadding)
                .statusBarsPadding()
                .padding(horizontal = 16.dp)
        ) {
            Spacer(modifier = Modifier.height(10.dp))

            // Top Brand Bar
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(40.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(Color(0xFF1A1509))
                            .border(0.9.dp, GoldColors.BorderGold, RoundedCornerShape(12.dp)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.AccountBalanceWallet,
                            contentDescription = null,
                            tint = GoldColors.GoldBright,
                            modifier = Modifier.size(21.dp)
                        )
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text(
                            text = "Gold Ledger",
                            color = GoldColors.TextPrimary,
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold,
                            letterSpacing = 0.2.sp
                        )
                        Text(
                            text = "Expense & Udhaar Tracker",
                            color = GoldColors.GoldMuted,
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Medium
                        )
                    }
                }

                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(50))
                        .background(GoldColors.CharcoalCard)
                        .border(0.8.dp, GoldColors.BorderGold, RoundedCornerShape(50))
                        .clickable { showAddDialog = true }
                        .padding(horizontal = 12.dp, vertical = 7.dp)
                ) {
                    Text(
                        text = "+ Add",
                        color = GoldColors.GoldBright,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            // Luxury Balance Card
            BalanceCard(
                totalBalance = totalBalance,
                totalIncome = totalIncome,
                totalExpense = totalExpense,
                pendingUdhaar = pendingUdhaar
            )

            Spacer(modifier = Modifier.height(16.dp))

            // Search Field
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                placeholder = {
                    Text(
                        text = "Search person, note, category...",
                        color = GoldColors.TextTertiary,
                        fontSize = 14.sp
                    )
                },
                leadingIcon = {
                    Icon(
                        imageVector = Icons.Rounded.Search,
                        contentDescription = "Search",
                        tint = GoldColors.GoldMuted,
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
                shape = RoundedCornerShape(14.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = GoldColors.GoldPrimary,
                    unfocusedBorderColor = GoldColors.BorderSubtle,
                    focusedTextColor = GoldColors.TextPrimary,
                    unfocusedTextColor = GoldColors.TextPrimary,
                    cursorColor = GoldColors.GoldPrimary,
                    focusedContainerColor = GoldColors.CharcoalCard,
                    unfocusedContainerColor = GoldColors.CharcoalCard
                ),
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(12.dp))

            // Filter Tabs
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                FilterTab.entries.forEach { tab ->
                    val isSelected = selectedTab == tab
                    val count = when (tab) {
                        FilterTab.ALL -> entries.size
                        FilterTab.INCOME -> entries.count { it.type == EntryType.INCOME }
                        FilterTab.EXPENSE -> entries.count { it.type == EntryType.EXPENSE }
                        FilterTab.UDHAAR -> entries.count { it.type == EntryType.UDHAAR }
                    }
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(
                                if (isSelected) Color(0x2CD4AF37) else GoldColors.CharcoalCard
                            )
                            .border(
                                width = if (isSelected) 1.dp else 0.7.dp,
                                color = if (isSelected) GoldColors.GoldPrimary else GoldColors.BorderSubtle,
                                shape = RoundedCornerShape(12.dp)
                            )
                            .clickable { selectedTab = tab }
                            .padding(vertical = 9.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = "${tab.label} ($count)",
                            color = if (isSelected) GoldColors.GoldBright else GoldColors.TextSecondary,
                            fontSize = 11.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium,
                            maxLines = 1
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(12.dp))

            // List Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "RECENT TRANSACTIONS",
                    color = GoldColors.GoldMuted,
                    fontSize = 10.sp,
                    fontWeight = FontWeight.SemiBold,
                    letterSpacing = 1.4.sp
                )
                Text(
                    text = "Swipe left to delete",
                    color = GoldColors.TextTertiary,
                    fontSize = 10.sp
                )
            }

            Spacer(modifier = Modifier.height(8.dp))

            // Transactions List or Empty State
            if (filteredEntries.isEmpty()) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f),
                    contentAlignment = Alignment.Center
                ) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.padding(horizontal = 32.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(58.dp)
                                .clip(CircleShape)
                                .background(GoldColors.CharcoalCard)
                                .border(0.8.dp, GoldColors.BorderGold, CircleShape),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.AccountBalanceWallet,
                                contentDescription = null,
                                tint = GoldColors.GoldMuted,
                                modifier = Modifier.size(26.dp)
                            )
                        }
                        Spacer(modifier = Modifier.height(14.dp))
                        Text(
                            text = if (searchQuery.isNotBlank()) "No matching entries" else "No entries yet",
                            color = GoldColors.TextPrimary,
                            fontSize = 16.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = if (searchQuery.isNotBlank()) {
                                "Try a different keyword or switch the filter tab."
                            } else {
                                "Tap the gold + button below to add your first income, expense or udhaar."
                            },
                            color = GoldColors.TextSecondary,
                            fontSize = 12.sp,
                            textAlign = TextAlign.Center
                        )
                    }
                }
            } else {
                LazyColumn(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                    contentPadding = PaddingValues(bottom = 96.dp)
                ) {
                    items(
                        items = filteredEntries,
                        key = { it.id }
                    ) { entry ->
                        SwipeableEntryRow(
                            entry = entry,
                            onDelete = {
                                val removed = entry
                                updateEntries(entries.filterNot { it.id == removed.id })
                                scope.launch {
                                    snackbarHostState.currentSnackbarData?.dismiss()
                                    val result = snackbarHostState.showSnackbar(
                                        message = "Deleted \"${removed.title}\"",
                                        actionLabel = "UNDO",
                                        duration = SnackbarDuration.Short
                                    )
                                    if (result == SnackbarResult.ActionPerformed) {
                                        updateEntries(entries + removed)
                                    }
                                }
                            },
                            onToggleSettled = {
                                updateEntries(
                                    entries.map {
                                        if (it.id == entry.id) it.copy(isSettled = !it.isSettled) else it
                                    }
                                )
                            },
                            modifier = Modifier.animateItem()
                        )
                    }
                }
            }
        }
    }

    if (showAddDialog) {
        AddEntryDialog(
            onDismiss = { showAddDialog = false },
            onAdd = { newEntry ->
                updateEntries(listOf(newEntry) + entries)
                showAddDialog = false
                scope.launch {
                    snackbarHostState.currentSnackbarData?.dismiss()
                    snackbarHostState.showSnackbar(
                        message = "Saved ${newEntry.type.label}",
                        duration = SnackbarDuration.Short
                    )
                }
            }
        )
    }
}