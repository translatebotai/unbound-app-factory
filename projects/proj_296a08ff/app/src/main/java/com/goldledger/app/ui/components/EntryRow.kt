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
            EntryRowContent(
                entry = entry,
                onToggleSettled = onToggleSettled
            )
        }
    )
}

@Composable
fun EntryRowContent(
    entry: LedgerEntry,
    onToggleSettled: () -> Unit,
    modifier: Modifier = Modifier
) {
    val rowShape = RoundedCornerShape(18.dp)
    val icon = LedgerCategories.iconFor(entry.category)

    val (accentColor, amountString) = when (entry.type) {
        EntryType.INCOME -> GoldColors.IncomeEmerald to LedgerFormat.currency(entry.amount, true)
        EntryType.EXPENSE -> GoldColors.ExpenseRose to "-${LedgerFormat.currency(entry.amount)}"
        EntryType.UDHAAR -> if (entry.isSettled) GoldColors.TextSecondary else GoldColors.UdhaarAmber to LedgerFormat.currency(entry.amount)
    }

    Box(
        modifier = modifier
            .fillMaxWidth()
            .clip(rowShape)
            .background(GoldColors.CharcoalCard)
            .border(0.8.dp, GoldColors.BorderSubtle, rowShape)
            .padding(14.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                modifier = Modifier.weight(1f)
            ) {
                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(accentColor.copy(alpha = 0.12f))
                        .border(0.7.dp, accentColor.copy(alpha = 0.3f), CircleShape),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = icon,
                        contentDescription = null,
                        tint = accentColor,
                        modifier = Modifier.size(20.dp)
                    )
                }

                Column(modifier = Modifier.weight(1f)) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Text(
                            text = entry.title.ifBlank { entry.category },
                            color = if (entry.isSettled) GoldColors.TextSecondary else GoldColors.TextPrimary,
                            fontSize = 15.sp,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            textDecoration = if (entry.isSettled) TextDecoration.LineThrough else null,
                            modifier = Modifier.weight(1f, false)
                        )
                        if (entry.type == EntryType.UDHAAR) {
                            Box(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(4.dp))
                                    .background(if (entry.isSettled) GoldColors.BorderSubtle else GoldColors.UdhaarAmber.copy(alpha = 0.15f))
                                    .padding(horizontal = 5.dp, vertical = 2.dp)
                            ) {
                                Text(
                                    text = if (entry.isSettled) "Settled" else "Udhaar",
                                    color = if (entry.isSettled) GoldColors.TextSecondary else GoldColors.UdhaarAmber,
                                    fontSize = 9.sp,
                                    fontWeight = FontWeight.Bold
                                )
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(2.dp))

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text(
                            text = entry.category,
                            color = GoldColors.TextSecondary,
                            fontSize = 12.sp
                        )
                        Text(
                            text = "•",
                            color = GoldColors.TextTertiary,
                            fontSize = 12.sp
                        )
                        Text(
                            text = LedgerFormat.dateTime(entry.timestampMillis),
                            color = GoldColors.TextSecondary,
                            fontSize = 11.sp
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.width(8.dp))

            Column(
                horizontalAlignment = Alignment.End,
                verticalArrangement = Arrangement.Center
            ) {
                Text(
                    text = amountString,
                    color = if (entry.isSettled) GoldColors.TextSecondary else accentColor,
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Bold,
                    textDecoration = if (entry.isSettled) TextDecoration.LineThrough else null,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )

                if (entry.type == EntryType.UDHAAR) {
                    Spacer(modifier = Modifier.height(4.dp))
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(50))
                            .clickable { onToggleSettled() }
                            .background(GoldColors.Obsidian)
                            .border(0.6.dp, GoldColors.BorderGold, RoundedCornerShape(50))
                            .padding(horizontal = 8.dp, vertical = 3.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.CheckCircle,
                            contentDescription = null,
                            tint = if (entry.isSettled) GoldColors.TextSecondary else GoldColors.GoldBright,
                            modifier = Modifier.size(12.dp)
                        )
                        Text(
                            text = if (entry.isSettled) "Mark Unpaid" else "Mark Settled",
                            color = if (entry.isSettled) GoldColors.TextSecondary else GoldColors.GoldBright,
                            fontSize = 10.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                }
            }
        }
    }
}