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
                .border(1.1.dp, GoldColors.GoldBorderBrush, dialogShape)
                .padding(20.dp)
        ) {
            // Header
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
                        .background(GoldColors.ElevatedCard)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = "Close",
                        tint = GoldColors.GoldBright,
                        modifier = Modifier.size(18.dp)
                    )
                }
            }

            Spacer(modifier = Modifier.height(18.dp))

            // Entry Type Selector
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(GoldColors.CharcoalCard)
                    .border(0.7.dp, GoldColors.BorderSubtle, RoundedCornerShape(14.dp))
                    .padding(4.dp),
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                EntryType.entries.forEach { type ->
                    val isSelected = selectedType == type
                    val activeAccent = when (type) {
                        EntryType.INCOME -> GoldColors.IncomeEmerald
                        EntryType.EXPENSE -> GoldColors.ExpenseRose
                        EntryType.UDHAAR -> GoldColors.UdhaarAmber
                    }
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(10.dp))
                            .background(if (isSelected) activeAccent.copy(alpha = 0.2f) else Color.Transparent)
                            .border(
                                width = if (isSelected) 0.9.dp else 0.dp,
                                color = if (isSelected) activeAccent.copy(alpha = 0.65f) else Color.Transparent,
                                shape = RoundedCornerShape(10.dp)
                            )
                            .clickable { selectedType = type }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = type.label,
                            color = if (isSelected) activeAccent else GoldColors.TextSecondary,
                            fontSize = 11.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium,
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
                label = { Text("Amount (₹)") },
                placeholder = { Text("0", color = GoldColors.TextTertiary) },
                prefix = {
                    Text(
                        text = "₹ ",
                        color = GoldColors.GoldBright,
                        fontWeight = FontWeight.Bold
                    )
                },
                isError = amountError != null,
                supportingText = amountError?.let { msg -> { Text(msg, color = GoldColors.ExpenseRose) } },
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                shape = RoundedCornerShape(14.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = GoldColors.GoldPrimary,
                    unfocusedBorderColor = GoldColors.BorderSubtle,
                    focusedLabelColor = GoldColors.GoldBright,
                    unfocusedLabelColor = GoldColors.TextSecondary,
                    focusedTextColor = GoldColors.TextPrimary,
                    unfocusedTextColor = GoldColors.TextPrimary,
                    cursorColor = GoldColors.GoldPrimary,
                    focusedContainerColor = GoldColors.CharcoalCard,
                    unfocusedContainerColor = GoldColors.CharcoalCard
                ),
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(10.dp))

            // Person / Note Input
            OutlinedTextField(
                value = noteText,
                onValueChange = { noteText = it },
                label = {
                    Text(
                        if (selectedType == EntryType.UDHAAR) "Person Name / Note" else "Note / Description"
                    )
                },
                placeholder = {
                    Text(
                        if (selectedType == EntryType.UDHAAR) "e.g. Aman Verma" else "e.g. Metro pass, coffee...",
                        color = GoldColors.TextTertiary
                    )
                },
                singleLine = true,
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words),
                shape = RoundedCornerShape(14.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = GoldColors.GoldPrimary,
                    unfocusedBorderColor = GoldColors.BorderSubtle,
                    focusedLabelColor = GoldColors.GoldBright,
                    unfocusedLabelColor = GoldColors.TextSecondary,
                    focusedTextColor = GoldColors.TextPrimary,
                    unfocusedTextColor = GoldColors.TextPrimary,
                    cursorColor = GoldColors.GoldPrimary,
                    focusedContainerColor = GoldColors.CharcoalCard,
                    unfocusedContainerColor = GoldColors.CharcoalCard
                ),
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(16.dp))

            Text(
                text = "CATEGORY",
                color = GoldColors.GoldMuted,
                fontSize = 10.sp,
                fontWeight = FontWeight.SemiBold,
                letterSpacing = 1.4.sp
            )

            Spacer(modifier = Modifier.height(8.dp))

            // Category Chips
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
                                if (isSelected) Color(0x33D4AF37) else GoldColors.CharcoalCard
                            )
                            .border(
                                width = if (isSelected) 1.dp else 0.7.dp,
                                color = if (isSelected) GoldColors.GoldPrimary else GoldColors.BorderSubtle,
                                shape = RoundedCornerShape(50)
                            )
                            .clickable { selectedCategory = category }
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = LedgerCategories.iconFor(category),
                            contentDescription = category,
                            tint = if (isSelected) GoldColors.GoldBright else GoldColors.TextSecondary,
                            modifier = Modifier.size(14.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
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

            // Submit Button
            Button(
                onClick = {
                    val amount = amountText.toDoubleOrNull()
                    if (amount == null || amount <= 0.0) {
                        amountError = "Enter a valid amount greater than 0"
                        return@Button
                    }
                    val finalTitle = noteText.trim().ifEmpty {
                        if (selectedType == EntryType.UDHAAR) "$selectedCategory Udhaar" else selectedCategory
                    }
                    onAdd(
                        LedgerEntry(
                            type = selectedType,
                            amount = amount,
                            title = finalTitle,
                            category = selectedCategory,
                            timestampMillis = System.currentTimeMillis(),
                            isSettled = false
                        )
                    )
                },
                colors = ButtonDefaults.buttonColors(
                    containerColor = GoldColors.GoldPrimary,
                    contentColor = GoldColors.AmoledBlack
                ),
                shape = RoundedCornerShape(14.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(50.dp)
            ) {
                Text(
                    text = "Save ${selectedType.label}",
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Bold
                )
            }
        }
    }
}