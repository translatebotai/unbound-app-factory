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

            // Entry Type selector
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(GoldColors.CharcoalCard)
                    .padding(4.dp),
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                EntryType.entries.forEach { type ->
                    val isSelected = type == selectedType
                    val chipColor = when (type) {
                        EntryType.INCOME -> GoldColors.IncomeEmerald
                        EntryType.EXPENSE -> GoldColors.ExpenseRose
                        EntryType.UDHAAR -> GoldColors.UdhaarAmber
                    }
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(10.dp))
                            .background(
                                if (isSelected) chipColor.copy(alpha = 0.18f) else Color.Transparent
                            )
                            .border(
                                width = if (isSelected) 0.9.dp else 0.dp,
                                color = if (isSelected) chipColor.copy(alpha = 0.65f) else Color.Transparent,
                                shape = RoundedCornerShape(10.dp)
                            )
                            .clickable { selectedType = type }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = type.shortLabel,
                            color = if (isSelected) chipColor else GoldColors.TextSecondary,
                            fontSize = 13.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            val fieldColors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = GoldColors.GoldPrimary,
                unfocusedBorderColor = GoldColors.BorderSubtle,
                focusedContainerColor = GoldColors.CharcoalCard,
                unfocusedContainerColor = GoldColors.CharcoalCard,
                focusedTextColor = GoldColors.TextPrimary,
                unfocusedTextColor = GoldColors.TextPrimary,
                focusedLabelColor = GoldColors.GoldBright,
                unfocusedLabelColor = GoldColors.TextSecondary,
                cursorColor = GoldColors.GoldPrimary,
                errorBorderColor = GoldColors.ExpenseRose,
                errorLabelColor = GoldColors.ExpenseRose
            )

            // Amount input
            OutlinedTextField(
                value = amountText,
                onValueChange = { input ->
                    if (input.matches(Regex("^\\d*\\.?\\d{0,2}$"))) {
                        amountText = input
                        amountError = null
                    }
                },
                label = { Text("Amount (₹)") },
                placeholder = { Text("0.00", color = GoldColors.TextTertiary) },
                singleLine = true,
                isError = amountError != null,
                supportingText = amountError?.let { error ->
                    { Text(text = error, color = GoldColors.ExpenseRose, fontSize = 11.sp) }
                },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                shape = RoundedCornerShape(14.dp),
                colors = fieldColors,
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(10.dp))

            // Note / Person name input
            OutlinedTextField(
                value = noteText,
                onValueChange = { noteText = it },
                label = {
                    Text(if (selectedType == EntryType.UDHAAR) "Person Name" else "Title / Note")
                },
                placeholder = {
                    Text(
                        text = if (selectedType == EntryType.UDHAAR) "e.g. Rohan Sharma" else "e.g. Grocery Shopping",
                        color = GoldColors.TextTertiary
                    )
                },
                singleLine = true,
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words),
                shape = RoundedCornerShape(14.dp),
                colors = fieldColors,
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(14.dp))

            Text(
                text = "CATEGORY",
                color = GoldColors.GoldMuted,
                fontSize = 11.sp,
                fontWeight = FontWeight.SemiBold,
                letterSpacing = 1.4.sp
            )

            Spacer(modifier = Modifier.height(8.dp))

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                categories.forEach { category ->
                    val isSelected = category == selectedCategory
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(50))
                            .background(
                                if (isSelected) Color(0x2BD4AF37) else GoldColors.CharcoalCard
                            )
                            .border(
                                width = 0.8.dp,
                                color = if (isSelected) GoldColors.GoldPrimary else GoldColors.BorderSubtle,
                                shape = RoundedCornerShape(50)
                            )
                            .clickable { selectedCategory = category }
                            .padding(horizontal = 12.dp, vertical = 7.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(5.dp)
                    ) {
                        Icon(
                            imageVector = LedgerCategories.iconFor(category),
                            contentDescription = category,
                            tint = if (isSelected) GoldColors.GoldBright else GoldColors.TextSecondary,
                            modifier = Modifier.size(14.dp)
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
                Button(
                    onClick = onDismiss,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = GoldColors.CharcoalCard,
                        contentColor = GoldColors.TextSecondary
                    ),
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier
                        .weight(1f)
                        .height(48.dp)
                        .border(0.8.dp, GoldColors.BorderSubtle, RoundedCornerShape(14.dp))
                ) {
                    Text(
                        text = "Cancel",
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }

                Spacer(modifier = Modifier.width(2.dp))

                Button(
                    onClick = {
                        val parsed = amountText.toDoubleOrNull()
                        if (parsed == null || parsed <= 0.0) {
                            amountError = "Enter a valid amount greater than 0"
                            return@Button
                        }
                        val title = noteText.trim().ifEmpty { selectedCategory }
                        onAdd(
                            LedgerEntry(
                                type = selectedType,
                                amount = parsed,
                                title = title,
                                category = selectedCategory
                            )
                        )
                    },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = GoldColors.GoldPrimary,
                        contentColor = GoldColors.AmoledBlack
                    ),
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier
                        .weight(1.3f)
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