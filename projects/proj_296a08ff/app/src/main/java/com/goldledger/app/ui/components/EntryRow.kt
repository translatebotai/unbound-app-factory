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
        modifier = modifier,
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
            EntryRow(
                entry = entry,
                onToggleSettled = onToggleSettled,
                modifier = Modifier.fillMaxWidth()
            )
        }
    )
}

@Composable
private fun EntryRow(
    entry: LedgerEntry,
    onToggleSettled: () -> Unit,
    modifier: Modifier = Modifier
) {
    val rowShape = RoundedCornerShape(18.dp)
    val accent = when (entry.type) {
        EntryType.INCOME -> GoldColors.IncomeEmerald
        EntryType.EXPENSE -> GoldColors.ExpenseRose
        EntryType.UDHAAR -> if (entry.isSettled) GoldColors.TextSecondary else GoldColors.UdhaarAmber
    }
    val signedAmount = when (entry.type) {
        EntryType.INCOME -> LedgerFormat.currency(entry.amount, showSign = true)
        EntryType.EXPENSE -> LedgerFormat.currency(-entry.amount)
        EntryType.UDHAAR -> LedgerFormat.currency(entry.amount)
    }
    val displayTitle = entry.title.ifBlank { entry.category }

    Row(
        modifier = modifier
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
        Box(
            modifier = Modifier
                .size(44.dp)
                .clip(CircleShape)
                .background(accent.copy(alpha = 0.14f))
                .border(0.7.dp, accent.copy(alpha = 0.3f), CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = LedgerCategories.iconFor(entry.category),
                contentDescription = entry.category,
                tint = accent,
                modifier = Modifier.size(21.dp)
            )
        }

        Spacer(modifier = Modifier.width(12.dp))

        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = displayTitle,
                color = if (entry.type == EntryType.UDHAAR && entry.isSettled) {
                    GoldColors.TextSecondary
                } else {
                    GoldColors.TextPrimary
                },
                fontSize = 15.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                textDecoration = if (entry.type == EntryType.UDHAAR && entry.isSettled) {
                    TextDecoration.LineThrough
                } else {
                    TextDecoration.None
                }
            )
            Spacer(modifier = Modifier.height(3.dp))
            Text(
                text = "${entry.category} • ${LedgerFormat.dateTime(entry.timestampMillis)}",
                color = GoldColors.TextTertiary,
                fontSize = 12.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }

        Spacer(modifier = Modifier.width(10.dp))

        Column(horizontalAlignment = Alignment.End) {
            Text(
                text = signedAmount,
                color = accent,
                fontSize = 15.sp,
                fontWeight = FontWeight.Bold,
                maxLines = 1,
                textDecoration = if (entry.type == EntryType.UDHAAR && entry.isSettled) {
                    TextDecoration.LineThrough
                } else {
                    TextDecoration.None
                }
            )

            if (entry.type == EntryType.UDHAAR) {
                Spacer(modifier = Modifier.height(4.dp))
                Row(
                    modifier = Modifier
                        .clip(RoundedCornerShape(50))
                        .background(
                            if (entry.isSettled) {
                                GoldColors.IncomeEmerald.copy(alpha = 0.14f)
                            } else {
                                GoldColors.UdhaarAmber.copy(alpha = 0.14f)
                            }
                        )
                        .border(
                            0.6.dp,
                            if (entry.isSettled) {
                                GoldColors.IncomeEmerald.copy(alpha = 0.45f)
                            } else {
                                GoldColors.UdhaarAmber.copy(alpha = 0.45f)
                            },
                            RoundedCornerShape(50)
                        )
                        .clickable { onToggleSettled() }
                        .padding(horizontal = 8.dp, vertical = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(3.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.CheckCircle,
                        contentDescription = if (entry.isSettled) "Settled" else "Mark settled",
                        tint = if (entry.isSettled) GoldColors.IncomeEmerald else GoldColors.UdhaarAmber,
                        modifier = Modifier.size(11.dp)
                    )
                    Text(
                        text = if (entry.isSettled) "Settled" else "Settle",
                        color = if (entry.isSettled) GoldColors.IncomeEmerald else GoldColors.UdhaarAmber,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }
    }
}