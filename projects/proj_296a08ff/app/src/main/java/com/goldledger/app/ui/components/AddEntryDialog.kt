package com.goldledger.app.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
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
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.goldledger.app.model.EntryType
import com.goldledger.app.model.LedgerCategories
import com.goldledger.app.model.LedgerEntry
import com.goldledger.app.ui.theme.GoldColors

@Composable
fun AddEntryDialog(
    onDismiss: () -> Unit,
    onAdd: (LedgerEntry) -> Unit
) {
    var selectedType by remember { mutableStateOf(EntryType.EXPENSE) }
    var amountText by remember { mutableStateOf("") }
    var noteText by remember { mutableStateOf("") }
    var selectedCategory by remember(selectedType) {
        mutableStateOf(LedgerCategories.forType(selectedType).first())
    }
    var amountError by remember { mutableStateOf<String?>(null) }

    val dialogShape = RoundedCornerShape(26.dp)
    val categories = LedgerCategories.forType(selectedType)

    val fieldColors = OutlinedTextFieldDefaults.colors(
        focusedBorderColor = GoldColors.GoldPrimary,
        unfocusedBorderColor = GoldColors.BorderSubtle,
        errorBorderColor = GoldColors.ExpenseRose,
        focusedTextColor = GoldColors.TextPrimary,
        unfocusedTextColor = GoldColors.TextPrimary,
        focusedContainerColor = GoldColors.CharcoalCard,
        unfocusedContainerColor = GoldColors.CharcoalCard,
        cursorColor = GoldColors.GoldBright,
        focusedLabelColor = GoldColors.GoldBright,
        unfocusedLabelColor = GoldColors.TextSecondary,
        focusedPlaceholderColor = GoldColors.TextTertiary,
        unfocusedPlaceholderColor = GoldColors.TextTertiary,
        focusedPrefixColor = GoldColors.GoldBright,
        unfocusedPrefixColor = GoldColors.TextSecondary
    )

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 18.dp)
                .clip(dialogShape)
                .background(GoldColors.Obsidian)
                .border(1.dp, GoldColors.GoldBorderBrush, dialogShape)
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
                        text = "New Entry",
                        color = GoldColors.TextPrimary,
                        fontSize = 20.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        text = "Record income, expense or udhaar",
                        color = GoldColors.TextSecondary,
                        fontSize = 12.sp
                    )
                }
                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier
                        .size(34.dp)
                        .clip(CircleShape)
                        .background(GoldColors.CharcoalCard)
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

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                EntryType.entries.forEach { type ->
                    val isSelected = selectedType == type
                    val accentColor = when (type) {
                        EntryType.INCOME -> GoldColors.IncomeEmerald
                        EntryType.EXPENSE -> GoldColors.ExpenseRose
                        EntryType.UDHAAR -> GoldColors.UdhaarAmber
                    }
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(14.dp))
                            .background(
                                if (isSelected) accentColor.copy(alpha = 0.16f)
                                else GoldColors.CharcoalCard
                            )
                            .border(
                                width = if (isSelected) 1.dp else 0.7.dp,
                                color = if (isSelected) accentColor else GoldColors.BorderSubtle,
                                shape = RoundedCornerShape(14.dp)
                            )
                            .clickable {
                                selectedType = type
                                amountError = null
                            }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = type.shortLabel,
                            color = if (isSelected) accentColor else GoldColors.TextSecondary,
                            fontSize = 12.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            OutlinedTextField(
                value = amountText,
                onValueChange = { raw ->
                    amountText = raw
                    amountError = null
                },
                label = { Text("Amount") },
                placeholder = { Text("0.00") },
                prefix = {
                    Text(
                        text = "₹ ",
                        fontWeight = FontWeight.SemiBold
                    )
                },
                isError = amountError != null,
                supportingText = if (amountError != null) {
                    {
                        Text(
                            text = amountError ?: "",
                            color = GoldColors.ExpenseRose,
                            fontSize = 11.sp
                        )
                    }
                } else null,
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                shape = RoundedCornerShape(14.dp),
                colors = fieldColors,
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(12.dp))

            OutlinedTextField(
                value = noteText,
                onValueChange = { noteText = it },
                label = {
                    Text(if (selectedType == EntryType.UDHAAR) "Person Name" else "Description")
                },
                placeholder = {
                    Text(
                        if (selectedType == EntryType.UDHAAR) "e.g. Rohan Sharma"
                        else "e.g. Groceries, Client Payment"
                    )
                },
                singleLine = true,
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
                shape = RoundedCornerShape(14.dp),
                colors = fieldColors,
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(16.dp))

            Text(
                text = "CATEGORY",
                color = GoldColors.TextSecondary,
                fontSize = 11.sp,
                fontWeight = FontWeight.SemiBold,
                letterSpacing = 1.2.sp
            )

            Spacer(modifier = Modifier.height(10.dp))

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                categories.forEach { category ->
                    val isSelected = selectedCategory == category
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(50))
                            .background(
                                if (isSelected) GoldColors.GoldPrimary.copy(alpha = 0.2f)
                                else GoldColors.CharcoalCard
                            )
                            .border(
                                width = if (isSelected) 1.dp else 0.7.dp,
                                color = if (isSelected) GoldColors.GoldPrimary else GoldColors.BorderSubtle,
                                shape = RoundedCornerShape(50)
                            )
                            .clickable { selectedCategory = category }
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = LedgerCategories.iconFor(category),
                            contentDescription = category,
                            tint = if (isSelected) GoldColors.GoldBright else GoldColors.TextSecondary,
                            modifier = Modifier.size(15.dp)
                        )
                        Text(
                            text = category,
                            color = if (isSelected) GoldColors.GoldBright else GoldColors.TextSecondary,
                            fontSize = 12.sp,
                            fontWeight = if (isSelected) FontWeight.SemiBold else FontWeight.Medium
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(22.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .height(48.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .background(GoldColors.CharcoalCard)
                        .border(0.8.dp, GoldColors.BorderSubtle, RoundedCornerShape(14.dp))
                        .clickable { onDismiss() },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "Cancel",
                        color = GoldColors.TextSecondary,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }

                Button(
                    onClick = {
                        val parsed = amountText.trim().replace(",", "").toDoubleOrNull()
                        if (parsed == null || !parsed.isFinite() || parsed <= 0.0) {
                            amountError = "Enter a valid amount greater than 0"
                            return@Button
                        }
                        val cleanTitle = noteText.trim().ifBlank { selectedCategory }
                        onAdd(
                            LedgerEntry(
                                type = selectedType,
                                amount = parsed,
                                title = cleanTitle,
                                category = selectedCategory
                            )
                        )
                    },
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = GoldColors.GoldPrimary,
                        contentColor = Color.Black
                    ),
                    modifier = Modifier
                        .weight(1.4f)
                        .height(48.dp)
                ) {
                    Text(
                        text = "Save Entry",
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        }
    }
}