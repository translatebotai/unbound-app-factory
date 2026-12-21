package com.goldledger.app.model

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.AttachMoney
import androidx.compose.material.icons.rounded.Category
import androidx.compose.material.icons.rounded.DirectionsCar
import androidx.compose.material.icons.rounded.MoreHoriz
import androidx.compose.material.icons.rounded.Payments
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material.icons.rounded.Restaurant
import androidx.compose.material.icons.rounded.ShoppingBag
import androidx.compose.material.icons.rounded.Work
import androidx.compose.ui.graphics.vector.ImageVector
import java.text.NumberFormat
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.UUID

enum class EntryType(val label: String, val shortLabel: String) {
    INCOME("Income", "Income"),
    EXPENSE("Expense", "Expense"),
    UDHAAR("Udhaar Given", "Udhaar")
}

enum class FilterTab(val label: String) {
    ALL("All"),
    INCOME("Income"),
    EXPENSE("Expense"),
    UDHAAR("Udhaar")
}

data class LedgerEntry(
    val id: String = UUID.randomUUID().toString(),
    val type: EntryType,
    val amount: Double,
    val title: String,
    val category: String,
    val timestampMillis: Long = System.currentTimeMillis(),
    val isSettled: Boolean = false
)

object LedgerCategories {
    val incomeCategories = listOf("Salary", "Business", "Freelance", "Bonus", "Other")
    val expenseCategories = listOf("Food", "Shopping", "Travel", "Bills", "Other")
    val udhaarCategories = listOf("Friend", "Family", "Colleague", "Business", "Other")

    fun forType(type: EntryType): List<String> = when (type) {
        EntryType.INCOME -> incomeCategories
        EntryType.EXPENSE -> expenseCategories
        EntryType.UDHAAR -> udhaarCategories
    }

    fun iconFor(category: String): ImageVector = when (category.lowercase(Locale.ROOT)) {
        "salary" -> Icons.Rounded.Work
        "business" -> Icons.Rounded.AccountBalanceWallet
        "freelance" -> Icons.Rounded.Payments
        "bonus" -> Icons.Rounded.AttachMoney
        "food" -> Icons.Rounded.Restaurant
        "shopping" -> Icons.Rounded.ShoppingBag
        "travel" -> Icons.Rounded.DirectionsCar
        "bills" -> Icons.Rounded.ReceiptLong
        "friend", "family", "colleague" -> Icons.Rounded.Person
        "other" -> Icons.Rounded.MoreHoriz
        else -> Icons.Rounded.Category
    }
}

object LedgerFormat {
    private val inrLocale = Locale.Builder().setLanguage("en").setRegion("IN").build()
    private val dateFormatter = DateTimeFormatter.ofPattern("dd MMM, hh:mm a", inrLocale)
        .withZone(ZoneId.systemDefault())

    fun currency(amount: Double, showSign: Boolean = false): String {
        val formatter = NumberFormat.getNumberInstance(inrLocale).apply {
            minimumFractionDigits = if (amount % 1.0 == 0.0) 0 else 2
            maximumFractionDigits = 2
        }
        val formatted = formatter.format(kotlin.math.abs(amount))
        val prefix = when {
            showSign && amount > 0 -> "+₹"
            amount < 0 -> "-₹"
            else -> "₹"
        }
        return "$prefix$formatted"
    }

    fun dateTime(timestampMillis: Long): String {
        return dateFormatter.format(Instant.ofEpochMilli(timestampMillis))
    }
}