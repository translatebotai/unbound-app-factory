package com.goldledger.app.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.DeleteOutline
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.SwipeToDismissBox
import androidx.compose.material3.SwipeToDismissBoxValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberSwipeToDismissBoxState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.goldledger.app.model.EntryType
import com.goldledger.app.model.LedgerCategories
import com.goldledger.app.model.LedgerEntry
import com.goldledger.app.model.LedgerFormat
import com.goldledger.app.ui.theme.GoldColors

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SwipeableEntryRow(
    entry: LedgerEntry,
    onDelete: () -> Unit,
    onToggleSettled: () -> Unit,
    modifier: Modifier = Modifier
) {
    val currentOnDelete by rememberUpdatedState(onDelete)
    val dismissState = rememberSwipeToDismissBoxState(
        confirmValueChange = { value ->
            if (value == SwipeToDismissBoxValue.EndToStart) {
                currentOnDelete()
                true
            } else {
                false
            }
        }
    )

    val rowShape = RoundedCornerShape(18.dp)

    SwipeToDismissBox(
        state = dismissState,
        enableDismissFromStartToEnd = false,
        enableDismissFromEndToStart = true,
        backgroundContent = {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .clip(rowShape)
                    .background(Color(0xFF3E1414))
                    .border(0.8.dp, GoldColors.ExpenseRose.copy(alpha = 0.45f), rowShape)
                    .padding(end = 22.dp),
                contentAlignment = Alignment.CenterEnd
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.DeleteOutline,
                        contentDescription = "Delete",
                        tint = GoldColors.ExpenseRose,
                        modifier = Modifier.size(20.dp)
                    )
                    Text(
                        text = "Delete",
                        color = GoldColors.ExpenseRose,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        },
        content = {
            EntryCard(
                entry = entry,
                onToggleSettled = onToggleSettled
            )
        },
        modifier = modifier
    )
}

@Composable
private fun EntryCard(
    entry: LedgerEntry,
    onToggleSettled: () -> Unit
) {
    val accent = when {
        entry.type == EntryType.INCOME -> GoldColors.IncomeEmerald
        entry.type == EntryType.EXPENSE -> GoldColors.ExpenseRose
        entry.isSettled -> GoldColors.IncomeEmerald
        else -> GoldColors.UdhaarAmber
    }

    val amountPrefix = when (entry.type) {
        EntryType.INCOME -> "+"
        EntryType.EXPENSE -> "-"
        EntryType.UDHAAR -> if (entry.isSettled) "✓ " else "-"
    }

    val rowShape = RoundedCornerShape(18.dp)

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(rowShape)
            .background(GoldColors.CharcoalCard)
            .border(
                width = 0.8.dp,
                color = if (entry.type == EntryType.UDHAAR && !entry.isSettled) {
                    GoldColors.UdhaarAmber.copy(alpha = 0.35f)
                } else {
                    GoldColors.BorderSubtle
                },
                shape = rowShape
            )
            .padding(horizontal = 14.dp, vertical = 13.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        // Category emblem
        Box(
            modifier = Modifier
                .size(44.dp)
                .clip(RoundedCornerShape(14.dp))
                .background(accent.copy(alpha = 0.12f))
                .border(0.7.dp, accent.copy(alpha = 0.28f), RoundedCornerShape(14.dp)),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = LedgerCategories.iconFor(entry.category),
                contentDescription = entry.category,
                tint = accent,
                modifier = Modifier.size(20.dp)
            )
        }

        Spacer(modifier = Modifier.width(12.dp))

        // Main title + metadata
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = entry.title.ifBlank { entry.category },
                color = if (entry.isSettled) GoldColors.TextSecondary else GoldColors.TextPrimary,
                fontSize = 15.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                textDecoration = if (entry.isSettled) TextDecoration.LineThrough else TextDecoration.None
            )
            Spacer(modifier = Modifier.height(4.dp))
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(Color(0xFF211C11))
                        .padding(horizontal = 6.dp, vertical = 2.dp)
                ) {
                    Text(
                        text = if (entry.type == EntryType.UDHAAR) "Udhaar • ${entry.category}" else entry.category,
                        color = GoldColors.GoldBright,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.Medium,
                        maxLines = 1
                    )
                }
                Text(
                    text = LedgerFormat.dateTime(entry.timestampMillis),
                    color = GoldColors.TextTertiary,
                    fontSize = 10.sp,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }

        Spacer(modifier = Modifier.width(10.dp))

        // Amount + optional settle pill for Udhaar
        Column(horizontalAlignment = Alignment.End) {
            Text(
                text = "$amountPrefix${LedgerFormat.currency(entry.amount)}",
                color = accent,
                fontSize = 15.sp,
                fontWeight = FontWeight.Bold,
                maxLines = 1
            )

            if (entry.type == EntryType.UDHAAR) {
                Spacer(modifier = Modifier.height(5.dp))
                Row(
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(
                            if (entry.isSettled) GoldColors.IncomeEmerald.copy(alpha = 0.14f)
                            else Color(0x28D4AF37)
                        )
                        .border(
                            0.6.dp,
                            if (entry.isSettled) GoldColors.IncomeEmerald.copy(alpha = 0.45f)
                            else GoldColors.BorderGold,
                            CircleShape
                        )
                        .clickable { onToggleSettled() }
                        .padding(horizontal = 8.dp, vertical = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(3.dp)
                ) {
                    if (entry.isSettled) {
                        Icon(
                            imageVector = Icons.Rounded.CheckCircle,
                            contentDescription = "Settled",
                            tint = GoldColors.IncomeEmerald,
                            modifier = Modifier.size(11.dp)
                        )
                    }
                    Text(
                        text = if (entry.isSettled) "Settled" else "Mark Paid",
                        color = if (entry.isSettled) GoldColors.IncomeEmerald else GoldColors.GoldBright,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }
    }
}