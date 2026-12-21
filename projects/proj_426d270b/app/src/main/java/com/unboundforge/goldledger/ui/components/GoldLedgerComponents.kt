package com.unboundforge.goldledger.ui.components

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.ArrowUpward
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Handshake
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.SwipeLeft
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.SwipeToDismissBox
import androidx.compose.material3.SwipeToDismissBoxValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberSwipeToDismissBoxState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.unboundforge.goldledger.data.AppWalletIcon
import com.unboundforge.goldledger.data.EntryCategory
import com.unboundforge.goldledger.data.EntryType
import com.unboundforge.goldledger.data.FilterTab
import com.unboundforge.goldledger.data.LedgerEntry
import com.unboundforge.goldledger.data.formatEntryDate
import com.unboundforge.goldledger.data.formatRupees
import com.unboundforge.goldledger.ui.theme.GoldColors

@Composable
fun LuxuryHeader(entryCount: Int) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(GoldColors.ObsidianElevated)
                    .border(1.dp, GoldColors.MetallicGoldBorderBrush, RoundedCornerShape(12.dp)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = AppWalletIcon,
                    contentDescription = "Gold Ledger",
                    tint = GoldColors.GoldPrimary,
                    modifier = Modifier.size(22.dp)
                )
            }
            Spacer(modifier = Modifier.width(12.dp))
            Column {
                Text(
                    text = "GOLD LEDGER",
                    style = MaterialTheme.typography.titleMedium.copy(
                        fontWeight = FontWeight.Bold,
                        letterSpacing = 1.6.sp
                    ),
                    color = GoldColors.GoldLight
                )
                Text(
                    text = "Expense & Udhaar Vault",
                    style = MaterialTheme.typography.labelMedium,
                    color = GoldColors.TextSecondary
                )
            }
        }

        Surface(
            shape = RoundedCornerShape(50),
            color = GoldColors.GoldSubtle,
            border = BorderStroke(1.dp, GoldColors.BorderGoldSoft)
        ) {
            Text(
                text = "$entryCount ENTRIES",
                style = MaterialTheme.typography.labelSmall,
                color = GoldColors.GoldLight,
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp)
            )
        }
    }
}

@Composable
fun TotalBalanceCard(
    netBalance: Double,
    totalIncome: Double,
    totalExpense: Double,
    totalUdhaarGiven: Double,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(26.dp))
            .background(GoldColors.LuxuryCardBrush)
            .border(
                width = 1.25.dp,
                brush = GoldColors.MetallicGoldBorderBrush,
                shape = RoundedCornerShape(26.dp)
            )
    ) {
        // Subtle radial gold shimmer in top-right corner
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(140.dp)
                .background(
                    Brush.radialGradient(
                        colors = listOf(
                            GoldColors.GoldPrimary.copy(alpha = 0.20f),
                            Color.Transparent
                        ),
                        radius = 480f
                    )
                )
        )

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(20.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "TOTAL AVAILABLE BALANCE",
                    style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.3.sp),
                    color = GoldColors.GoldPrimary
                )
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(GoldColors.GoldSubtle)
                        .padding(horizontal = 8.dp, vertical = 4.dp)
                ) {
                    Text(
                        text = "INR ₹",
                        style = MaterialTheme.typography.labelSmall,
                        color = GoldColors.GoldLight
                    )
                }
            }

            Spacer(modifier = Modifier.height(10.dp))

            Text(
                text = formatRupees(netBalance),
                style = MaterialTheme.typography.displaySmall.copy(
                    fontWeight = FontWeight.ExtraBold,
                    brush = if (netBalance >= 0) GoldColors.MetallicGoldBrush else null
                ),
                color = if (netBalance >= 0) GoldColors.GoldLight else GoldColors.CrimsonExpense,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )

            Spacer(modifier = Modifier.height(6.dp))

            Text(
                text = if (totalUdhaarGiven > 0) {
                    "Receivable Udhaar: ${formatRupees(totalUdhaarGiven)} • Net Worth: ${formatRupees(netBalance + totalUdhaarGiven)}"
                } else {
                    "Income minus expenses & udhaar given"
                },
                style = MaterialTheme.typography.labelMedium,
                color = GoldColors.TextSecondary,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )

            Spacer(modifier = Modifier.height(18.dp))

            HorizontalDivider(
                thickness = 1.dp,
                color = GoldColors.BorderHairline
            )

            Spacer(modifier = Modifier.height(16.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                BalanceStatPill(
                    label = "Income",
                    amount = formatRupees(totalIncome),
                    icon = Icons.Rounded.ArrowDownward,
                    accent = GoldColors.EmeraldIncome,
                    bg = GoldColors.EmeraldBg,
                    modifier = Modifier.weight(1f)
                )
                BalanceStatPill(
                    label = "Expense",
                    amount = formatRupees(totalExpense),
                    icon = Icons.Rounded.ArrowUpward,
                    accent = GoldColors.CrimsonExpense,
                    bg = GoldColors.CrimsonBg,
                    modifier = Modifier.weight(1f)
                )
                BalanceStatPill(
                    label = "Udhaar",
                    amount = formatRupees(totalUdhaarGiven),
                    icon = Icons.Rounded.Handshake,
                    accent = GoldColors.AmberUdhaar,
                    bg = GoldColors.AmberBg,
                    modifier = Modifier.weight(1f)
                )
            }
        }
    }
}

@Composable
private fun BalanceStatPill(
    label: String,
    amount: String,
    icon: ImageVector,
    accent: Color,
    bg: Color,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(16.dp))
            .background(GoldColors.AmoledBlack.copy(alpha = 0.55f))
            .border(1.dp, GoldColors.BorderHairline, RoundedCornerShape(16.dp))
            .padding(horizontal = 10.dp, vertical = 10.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(20.dp)
                    .clip(CircleShape)
                    .background(bg),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = label,
                    tint = accent,
                    modifier = Modifier.size(12.dp)
                )
            }
            Spacer(modifier = Modifier.width(6.dp))
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = GoldColors.TextSecondary,
                maxLines = 1
            )
        }
        Spacer(modifier = Modifier.height(6.dp))
        Text(
            text = amount,
            style = MaterialTheme.typography.labelMedium.copy(
                fontWeight = FontWeight.Bold,
                fontSize = 12.5.sp
            ),
            color = accent,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis
        )
    }
}

@Composable
fun LedgerSearchBar(
    query: String,
    onQueryChange: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    OutlinedTextField(
        value = query,
        onValueChange = onQueryChange,
        singleLine = true,
        placeholder = {
            Text(
                text = "Search person, note, category or ₹...",
                style = MaterialTheme.typography.bodyMedium,
                color = GoldColors.TextMuted
            )
        },
        leadingIcon = {
            Icon(
                imageVector = Icons.Rounded.Search,
                contentDescription = "Search",
                tint = GoldColors.GoldPrimary,
                modifier = Modifier.size(20.dp)
            )
        },
        trailingIcon = {
            if (query.isNotEmpty()) {
                IconButton(onClick = { onQueryChange("") }) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = "Clear search",
                        tint = GoldColors.TextSecondary,
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
        },
        shape = RoundedCornerShape(16.dp),
        colors = OutlinedTextFieldDefaults.colors(
            focusedBorderColor = GoldColors.GoldPrimary,
            unfocusedBorderColor = GoldColors.BorderHairline,
            focusedContainerColor = GoldColors.ObsidianCard,
            unfocusedContainerColor = GoldColors.ObsidianCard,
            focusedTextColor = GoldColors.TextPrimary,
            unfocusedTextColor = GoldColors.TextPrimary,
            cursorColor = GoldColors.GoldLight
        ),
        modifier = modifier.fillMaxWidth()
    )
}

@Composable
fun FilterTabsRow(
    selectedTab: FilterTab,
    counts: Map<FilterTab, Int>,
    onTabSelected: (FilterTab) -> Unit,
    modifier: Modifier = Modifier
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        FilterTab.entries.forEach { tab ->
            val selected = tab == selectedTab
            val bgColor by animateColorAsState(
                targetValue = if (selected) GoldColors.GoldPrimary else GoldColors.ObsidianCard,
                animationSpec = tween(180),
                label = "tabBg"
            )
            val contentColor by animateColorAsState(
                targetValue = if (selected) GoldColors.AmoledBlack else GoldColors.TextSecondary,
                animationSpec = tween(180),
                label = "tabText"
            )
            val count = counts[tab] ?: 0

            Row(
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .background(bgColor)
                    .border(
                        width = 1.dp,
                        color = if (selected) GoldColors.GoldLight else GoldColors.BorderHairline,
                        shape = RoundedCornerShape(50)
                    )
                    .clickable { onTabSelected(tab) }
                    .padding(horizontal = 14.dp, vertical = 9.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = tab.label,
                    style = MaterialTheme.typography.labelMedium.copy(
                        fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
                    ),
                    color = contentColor
                )
                Spacer(modifier = Modifier.width(6.dp))
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(50))
                        .background(
                            if (selected) GoldColors.AmoledBlack.copy(alpha = 0.22f)
                            else GoldColors.ObsidianElevated
                        )
                        .padding(horizontal = 6.dp, vertical = 1.dp)
                ) {
                    Text(
                        text = count.toString(),
                        style = MaterialTheme.typography.labelSmall.copy(fontSize = 10.sp),
                        color = if (selected) GoldColors.AmoledBlack else GoldColors.GoldPrimary
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SwipeableEntryItem(
    entry: LedgerEntry,
    onDelete: (LedgerEntry) -> Unit
) {
    val dismissState = rememberSwipeToDismissBoxState(
        confirmValueChange = { value ->
            if (value == SwipeToDismissBoxValue.EndToStart) {
                onDelete(entry)
                true
            } else {
                false
            }
        }
    )

    SwipeToDismissBox(
        state = dismissState,
        enableDismissFromStartToEnd = false,
        enableDismissFromEndToStart = true,
        backgroundContent = {
            val isDeleting = dismissState.targetValue == SwipeToDismissBoxValue.EndToStart
            val bg by animateColorAsState(
                targetValue = if (isDeleting) GoldColors.CrimsonDeep else Color(0xFF221212),
                animationSpec = tween(150),
                label = "deleteBg"
            )
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .clip(RoundedCornerShape(20.dp))
                    .background(bg)
                    .border(1.dp, GoldColors.CrimsonExpense.copy(alpha = 0.45f), RoundedCornerShape(20.dp))
                    .padding(horizontal = 22.dp),
                contentAlignment = Alignment.CenterEnd
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = "DELETE",
                        style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.sp),
                        color = GoldColors.CrimsonExpense
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Icon(
                        imageVector = Icons.Rounded.Delete,
                        contentDescription = "Delete entry",
                        tint = GoldColors.CrimsonExpense,
                        modifier = Modifier.size(20.dp)
                    )
                }
            }
        }
    ) {
        EntryRowCard(entry = entry)
    }
}

@Composable
private fun EntryRowCard(entry: LedgerEntry) {
    val (accent, badgeBg, sign) = when (entry.type) {
        EntryType.INCOME -> Triple(GoldColors.EmeraldIncome, GoldColors.EmeraldBg, "+")
        EntryType.EXPENSE -> Triple(GoldColors.CrimsonExpense, GoldColors.CrimsonBg, "-")
        EntryType.UDHAAR -> Triple(GoldColors.AmberUdhaar, GoldColors.AmberBg, "")
    }

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .background(GoldColors.ObsidianCard)
            .border(1.dp, GoldColors.BorderHairline, RoundedCornerShape(20.dp))
            .padding(horizontal = 14.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            modifier = Modifier
                .size(46.dp)
                .clip(RoundedCornerShape(14.dp))
                .background(badgeBg)
                .border(1.dp, accent.copy(alpha = 0.25f), RoundedCornerShape(14.dp)),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = entry.category.icon,
                contentDescription = entry.category.label,
                tint = accent,
                modifier = Modifier.size(22.dp)
            )
        }

        Spacer(modifier = Modifier.width(14.dp))

        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = entry.title,
                style = MaterialTheme.typography.titleMedium.copy(fontSize = 15.sp),
                color = GoldColors.TextPrimary,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            Spacer(modifier = Modifier.height(3.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    text = entry.category.label,
                    style = MaterialTheme.typography.labelSmall,
                    color = GoldColors.GoldPrimary
                )
                Text(
                    text = "  •  ",
                    style = MaterialTheme.typography.labelSmall,
                    color = GoldColors.TextMuted
                )
                Text(
                    text = formatEntryDate(entry.timestampMillis),
                    style = MaterialTheme.typography.labelSmall,
                    color = GoldColors.TextSecondary,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }

        Spacer(modifier = Modifier.width(10.dp))

        Column(horizontalAlignment = Alignment.End) {
            Text(
                text = formatRupees(entry.amount, showSign = sign.isNotEmpty(), prefixSign = sign),
                style = MaterialTheme.typography.titleMedium.copy(
                    fontWeight = FontWeight.Bold,
                    fontSize = 15.5.sp
                ),
                color = accent,
                maxLines = 1
            )
            Spacer(modifier = Modifier.height(3.dp))
            Text(
                text = when (entry.type) {
                    EntryType.INCOME -> "RECEIVED"
                    EntryType.EXPENSE -> "SPENT"
                    EntryType.UDHAAR -> "UDHAAR"
                },
                style = MaterialTheme.typography.labelSmall.copy(
                    fontSize = 9.5.sp,
                    letterSpacing = 0.7.sp
                ),
                color = GoldColors.TextMuted
            )
        }
    }
}

@Composable
fun EmptyEntriesState(hasSearchOrFilter: Boolean) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 48.dp, horizontal = 24.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Box(
            modifier = Modifier
                .size(64.dp)
                .clip(CircleShape)
                .background(GoldColors.ObsidianCard)
                .border(1.dp, GoldColors.BorderGoldSoft, CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = if (hasSearchOrFilter) Icons.Rounded.Search else AppWalletIcon,
                contentDescription = null,
                tint = GoldColors.GoldPrimary,
                modifier = Modifier.size(28.dp)
            )
        }
        Spacer(modifier = Modifier.height(14.dp))
        Text(
            text = if (hasSearchOrFilter) "No matching entries" else "Your vault is empty",
            style = MaterialTheme.typography.titleMedium,
            color = GoldColors.TextPrimary
        )
        Spacer(modifier = Modifier.height(4.dp))
        Text(
            text = if (hasSearchOrFilter) {
                "Try clearing your search or switching filter tabs."
            } else {
                "Tap + Add Entry to log income, expense, or udhaar."
            },
            style = MaterialTheme.typography.bodyMedium,
            color = GoldColors.TextSecondary
        )
    }
}

@Composable
fun SwipeHintBar() {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = "RECENT TRANSACTIONS",
            style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.2.sp),
            color = GoldColors.GoldPrimary
        )
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(
                imageVector = Icons.Rounded.SwipeLeft,
                contentDescription = null,
                tint = GoldColors.TextMuted,
                modifier = Modifier.size(14.dp)
            )
            Spacer(modifier = Modifier.width(4.dp))
            Text(
                text = "Swipe left to delete",
                style = MaterialTheme.typography.labelSmall,
                color = GoldColors.TextMuted
            )
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun AddEntryDialog(
    onDismiss: () -> Unit,
    onSave: (type: EntryType, amount: Double, title: String, category: EntryCategory) -> Unit
) {
    var selectedType by remember { mutableStateOf(EntryType.EXPENSE) }
    var amountText by remember { mutableStateOf("") }
    var titleText by remember { mutableStateOf("") }
    var selectedCategory by remember { mutableStateOf(EntryCategory.FOOD) }
    var amountError by remember { mutableStateOf<String?>(null) }

    val quickAmounts = listOf(100, 500, 1000, 5000)

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 18.dp)
                .clip(RoundedCornerShape(28.dp))
                .background(GoldColors.ObsidianCard)
                .border(1.25.dp, GoldColors.MetallicGoldBorderBrush, RoundedCornerShape(28.dp))
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(20.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            text = "Add Entry",
                            style = MaterialTheme.typography.headlineSmall,
                            color = GoldColors.GoldLight
                        )
                        Text(
                            text = "Saved privately on your device",
                            style = MaterialTheme.typography.labelMedium,
                            color = GoldColors.TextSecondary
                        )
                    }
                    IconButton(
                        onClick = onDismiss,
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(GoldColors.ObsidianElevated)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Close,
                            contentDescription = "Close",
                            tint = GoldColors.TextSecondary,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }

                Spacer(modifier = Modifier.height(18.dp))

                // 3-Way Type Selector: Income / Expense / Udhaar Given
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(14.dp))
                        .background(GoldColors.AmoledBlack)
                        .border(1.dp, GoldColors.BorderHairline, RoundedCornerShape(14.dp))
                        .padding(4.dp),
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    EntryType.entries.forEach { type ->
                        val active = type == selectedType
                        val activeColor = when (type) {
                            EntryType.INCOME -> GoldColors.EmeraldIncome
                            EntryType.EXPENSE -> GoldColors.CrimsonExpense
                            EntryType.UDHAAR -> GoldColors.AmberUdhaar
                        }
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(10.dp))
                                .background(
                                    if (active) activeColor.copy(alpha = 0.20f) else Color.Transparent
                                )
                                .border(
                                    width = if (active) 1.dp else 0.dp,
                                    color = if (active) activeColor.copy(alpha = 0.65f) else Color.Transparent,
                                    shape = RoundedCornerShape(10.dp)
                                )
                                .clickable {
                                    selectedType = type
                                    selectedCategory = EntryCategory.defaultFor(type)
                                }
                                .padding(vertical = 10.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = when (type) {
                                    EntryType.INCOME -> "Income"
                                    EntryType.EXPENSE -> "Expense"
                                    EntryType.UDHAAR -> "Udhaar"
                                },
                                style = MaterialTheme.typography.labelMedium.copy(
                                    fontWeight = if (active) FontWeight.Bold else FontWeight.Medium
                                ),
                                color = if (active) activeColor else GoldColors.TextSecondary,
                                maxLines = 1
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(16.dp))

                // Amount Input
                OutlinedTextField(
                    value = amountText,
                    onValueChange = { input ->
                        val filtered = input.filter { it.isDigit() || it == '.' }
                        if (filtered.count { it == '.' } <= 1) {
                            amountText = filtered
                            amountError = null
                        }
                    },
                    singleLine = true,
                    label = { Text("Amount (₹)") },
                    placeholder = { Text("0.00", color = GoldColors.TextMuted) },
                    prefix = {
                        Text(
                            text = "₹ ",
                            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
                            color = GoldColors.GoldLight
                        )
                    },
                    isError = amountError != null,
                    supportingText = amountError?.let { msg ->
                        { Text(msg, color = GoldColors.CrimsonExpense) }
                    },
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                    shape = RoundedCornerShape(14.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = GoldColors.GoldPrimary,
                        unfocusedBorderColor = GoldColors.BorderHairline,
                        focusedLabelColor = GoldColors.GoldLight,
                        unfocusedLabelColor = GoldColors.TextSecondary,
                        focusedContainerColor = GoldColors.AmoledBlack,
                        unfocusedContainerColor = GoldColors.AmoledBlack,
                        focusedTextColor = GoldColors.TextPrimary,
                        unfocusedTextColor = GoldColors.TextPrimary,
                        cursorColor = GoldColors.GoldLight
                    ),
                    modifier = Modifier.fillMaxWidth()
                )

                Spacer(modifier = Modifier.height(8.dp))

                // Quick Amount Chips
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    quickAmounts.forEach { preset ->
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(10.dp))
                                .background(GoldColors.ObsidianElevated)
                                .border(1.dp, GoldColors.BorderHairline, RoundedCornerShape(10.dp))
                                .clickable {
                                    val current = amountText.toDoubleOrNull() ?: 0.0
                                    val next = current + preset
                                    amountText = if (next % 1.0 == 0.0) next.toLong().toString() else next.toString()
                                    amountError = null
                                }
                                .padding(vertical = 7.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = "+₹$preset",
                                style = MaterialTheme.typography.labelSmall,
                                color = GoldColors.GoldPrimary
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(14.dp))

                // Person / Note Input
                OutlinedTextField(
                    value = titleText,
                    onValueChange = { titleText = it },
                    singleLine = true,
                    label = {
                        Text(
                            when (selectedType) {
                                EntryType.INCOME -> "Source / Note"
                                EntryType.EXPENSE -> "Person / Note"
                                EntryType.UDHAAR -> "Person Name / Note"
                            }
                        )
                    },
                    placeholder = {
                        Text(
                            text = when (selectedType) {
                                EntryType.INCOME -> "e.g., Salary, Freelance"
                                EntryType.EXPENSE -> "e.g., Dinner, Uber Ride"
                                EntryType.UDHAAR -> "e.g., Amit Verma"
                            },
                            color = GoldColors.TextMuted
                        )
                    },
                    keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words),
                    shape = RoundedCornerShape(14.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = GoldColors.GoldPrimary,
                        unfocusedBorderColor = GoldColors.BorderHairline,
                        focusedLabelColor = GoldColors.GoldLight,
                        unfocusedLabelColor = GoldColors.TextSecondary,
                        focusedContainerColor = GoldColors.AmoledBlack,
                        unfocusedContainerColor = GoldColors.AmoledBlack,
                        focusedTextColor = GoldColors.TextPrimary,
                        unfocusedTextColor = GoldColors.TextPrimary,
                        cursorColor = GoldColors.GoldLight
                    ),
                    modifier = Modifier.fillMaxWidth()
                )

                Spacer(modifier = Modifier.height(16.dp))

                Text(
                    text = "CATEGORY",
                    style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.2.sp),
                    color = GoldColors.GoldPrimary
                )

                Spacer(modifier = Modifier.height(10.dp))

                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    EntryCategory.entries.forEach { category ->
                        val active = category == selectedCategory
                        Row(
                            modifier = Modifier
                                .clip(RoundedCornerShape(50))
                                .background(
                                    if (active) GoldColors.GoldPrimary else GoldColors.AmoledBlack
                                )
                                .border(
                                    width = 1.dp,
                                    color = if (active) GoldColors.GoldLight else GoldColors.BorderHairline,
                                    shape = RoundedCornerShape(50)
                                )
                                .clickable { selectedCategory = category }
                                .padding(horizontal = 12.dp, vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                imageVector = category.icon,
                                contentDescription = category.label,
                                tint = if (active) GoldColors.AmoledBlack else GoldColors.GoldPrimary,
                                modifier = Modifier.size(15.dp)
                            )
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(
                                text = category.label,
                                style = MaterialTheme.typography.labelMedium.copy(
                                    fontWeight = if (active) FontWeight.Bold else FontWeight.Medium
                                ),
                                color = if (active) GoldColors.AmoledBlack else GoldColors.TextPrimary
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(22.dp))

                // Save Button (Metallic Gold Gradient)
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(RoundedCornerShape(16.dp))
                        .background(GoldColors.MetallicGoldBrush)
                        .clickable {
                            val parsed = amountText.toDoubleOrNull()
                            if (parsed == null || parsed <= 0.0) {
                                amountError = "Please enter a valid amount greater than ₹0"
                            } else {
                                onSave(selectedType, parsed, titleText, selectedCategory)
                            }
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "SAVE ENTRY",
                        style = MaterialTheme.typography.titleMedium.copy(
                            fontWeight = FontWeight.ExtraBold,
                            letterSpacing = 1.sp
                        ),
                        color = GoldColors.AmoledBlack
                    )
                }
            }
        }
    }
}