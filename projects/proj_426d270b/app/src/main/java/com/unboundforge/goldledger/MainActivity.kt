package com.unboundforge.goldledger

import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarDuration
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.SnackbarResult
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.unboundforge.goldledger.data.FilterTab
import com.unboundforge.goldledger.ui.LedgerViewModel
import com.unboundforge.goldledger.ui.components.AddEntryDialog
import com.unboundforge.goldledger.ui.components.EmptyEntriesState
import com.unboundforge.goldledger.ui.components.FilterTabsRow
import com.unboundforge.goldledger.ui.components.LedgerSearchBar
import com.unboundforge.goldledger.ui.components.LuxuryHeader
import com.unboundforge.goldledger.ui.components.SwipeHintBar
import com.unboundforge.goldledger.ui.components.SwipeableEntryItem
import com.unboundforge.goldledger.ui.components.TotalBalanceCard
import com.unboundforge.goldledger.ui.theme.GoldColors
import com.unboundforge.goldledger.ui.theme.GoldLedgerTheme
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.BLACK),
            navigationBarStyle = SystemBarStyle.dark(Color.BLACK)
        )
        setContent {
            GoldLedgerTheme {
                GoldLedgerApp()
            }
        }
    }
}

@Composable
private fun GoldLedgerApp(viewModel: LedgerViewModel = viewModel()) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    val coroutineScope = rememberCoroutineScope()

    val counts = remember(uiState.entries) {
        mapOf(
            FilterTab.ALL to uiState.countAll,
            FilterTab.INCOME to uiState.countIncome,
            FilterTab.EXPENSE to uiState.countExpense,
            FilterTab.UDHAAR to uiState.countUdhaar
        )
    }

    Scaffold(
        containerColor = GoldColors.AmoledBlack,
        modifier = Modifier
            .fillMaxSize()
            .background(GoldColors.AmoledBlack)
            .windowInsetsPadding(WindowInsets.safeDrawing),
        snackbarHost = {
            SnackbarHost(hostState = snackbarHostState) { data ->
                Snackbar(
                    snackbarData = data,
                    containerColor = GoldColors.ObsidianElevated,
                    contentColor = GoldColors.TextPrimary,
                    actionColor = GoldColors.GoldLight,
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp)
                )
            }
        },
        floatingActionButton = {
            Box(
                modifier = Modifier
                    .shadow(14.dp, RoundedCornerShape(50), ambientColor = GoldColors.GoldPrimary)
                    .clip(RoundedCornerShape(50))
                    .background(GoldColors.MetallicGoldBrush)
                    .clickable { viewModel.openAddDialog() }
                    .padding(horizontal = 20.dp, vertical = 14.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = Icons.Rounded.Add,
                        contentDescription = "Add Entry",
                        tint = GoldColors.AmoledBlack,
                        modifier = Modifier.size(20.dp)
                    )
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        text = "Add Entry",
                        style = MaterialTheme.typography.titleMedium.copy(
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = 14.5.sp,
                            letterSpacing = 0.3.sp
                        ),
                        color = GoldColors.AmoledBlack
                    )
                }
            }
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .background(GoldColors.AmoledBlack)
                .padding(innerPadding)
        ) {
            LuxuryHeader(entryCount = uiState.countAll)

            LazyColumn(
                modifier = Modifier.fillMaxSize(),
                contentPadding = PaddingValues(
                    start = 18.dp,
                    end = 18.dp,
                    top = 6.dp,
                    bottom = 104.dp
                ),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                item(key = "balance_card") {
                    TotalBalanceCard(
                        netBalance = uiState.netBalance,
                        totalIncome = uiState.totalIncome,
                        totalExpense = uiState.totalExpense,
                        totalUdhaarGiven = uiState.totalUdhaarGiven
                    )
                }

                item(key = "search_bar") {
                    Spacer(modifier = Modifier.height(4.dp))
                    LedgerSearchBar(
                        query = uiState.searchQuery,
                        onQueryChange = viewModel::onSearchQueryChange
                    )
                }

                item(key = "filter_tabs") {
                    FilterTabsRow(
                        selectedTab = uiState.selectedTab,
                        counts = counts,
                        onTabSelected = viewModel::onTabSelected
                    )
                }

                item(key = "section_header") {
                    Spacer(modifier = Modifier.height(2.dp))
                    SwipeHintBar()
                }

                if (uiState.filteredEntries.isEmpty()) {
                    item(key = "empty_state") {
                        EmptyEntriesState(
                            hasSearchOrFilter = uiState.searchQuery.isNotBlank() ||
                                uiState.selectedTab != FilterTab.ALL
                        )
                    }
                } else {
                    items(
                        items = uiState.filteredEntries,
                        key = { it.id }
                    ) { entry ->
                        SwipeableEntryItem(
                            entry = entry,
                            onDelete = { deleted ->
                                viewModel.deleteEntry(deleted)
                                coroutineScope.launch {
                                    snackbarHostState.currentSnackbarData?.dismiss()
                                    val result = snackbarHostState.showSnackbar(
                                        message = "Deleted \"${deleted.title}\"",
                                        actionLabel = "UNDO",
                                        duration = SnackbarDuration.Short
                                    )
                                    if (result == SnackbarResult.ActionPerformed) {
                                        viewModel.undoLastDelete()
                                    }
                                }
                            }
                        )
                    }
                }
            }
        }

        if (uiState.isAddDialogOpen) {
            AddEntryDialog(
                onDismiss = viewModel::closeAddDialog,
                onSave = { type, amount, title, category ->
                    viewModel.addEntry(type, amount, title, category)
                }
            )
        }
    }
}