package com.unboundforge.goldledger.data

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.DirectionsCar
import androidx.compose.material.icons.rounded.Fastfood
import androidx.compose.material.icons.rounded.Handshake
import androidx.compose.material.icons.rounded.MoreHoriz
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material.icons.rounded.ShoppingBag
import androidx.compose.material.icons.rounded.Storefront
import androidx.compose.material.icons.rounded.Work
import androidx.compose.ui.graphics.vector.ImageVector
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID

enum class EntryType(val label: String) {
    INCOME("Income"),
    EXPENSE("Expense"),
    UDHAAR("Udhaar Given");

    companion object {
        fun fromName(name: String): EntryType =
            entries.firstOrNull { it.name == name } ?: EXPENSE
    }
}

enum class FilterTab(val label: String) {
    ALL("All"),
    INCOME("Income"),
    EXPENSE("Expense"),
    UDHAAR("Udhaar")
}

enum class EntryCategory(val label: String, val icon: ImageVector) {
    FOOD("Food", Icons.Rounded.Fastfood),
    TRAVEL("Travel", Icons.Rounded.DirectionsCar),
    BILLS("Bills", Icons.Rounded.ReceiptLong),
    SHOPPING("Shopping", Icons.Rounded.ShoppingBag),
    SALARY("Salary", Icons.Rounded.Work),
    BUSINESS("Business", Icons.Rounded.Storefront),
    UDHAAR("Udhaar", Icons.Rounded.Handshake),
    OTHER("Other", Icons.Rounded.MoreHoriz);

    companion object {
        fun fromName(name: String): EntryCategory =
            entries.firstOrNull { it.name == name } ?: OTHER

        fun defaultFor(type: EntryType): EntryCategory = when (type) {
            EntryType.INCOME -> SALARY
            EntryType.EXPENSE -> FOOD
            EntryType.UDHAAR -> UDHAAR
        }
    }
}

data class LedgerEntry(
    val id: String = UUID.randomUUID().toString(),
    val type: EntryType,
    val amount: Double,
    val title: String,
    val category: EntryCategory,
    val timestampMillis: Long = System.currentTimeMillis()
)

data class LedgerUiState(
    val entries: List<LedgerEntry> = emptyList(),
    val searchQuery: String = "",
    val selectedTab: FilterTab = FilterTab.ALL,
    val isAddDialogOpen: Boolean = false
) {
    val totalIncome: Double
        get() = entries.filter { it.type == EntryType.INCOME }.sumOf { it.amount }

    val totalExpense: Double
        get() = entries.filter { it.type == EntryType.EXPENSE }.sumOf { it.amount }

    val totalUdhaarGiven: Double
        get() = entries.filter { it.type == EntryType.UDHAAR }.sumOf { it.amount }

    val netBalance: Double
        get() = totalIncome - totalExpense - totalUdhaarGiven

    val countAll: Int get() = entries.size
    val countIncome: Int get() = entries.count { it.type == EntryType.INCOME }
    val countExpense: Int get() = entries.count { it.type == EntryType.EXPENSE }
    val countUdhaar: Int get() = entries.count { it.type == EntryType.UDHAAR }

    val filteredEntries: List<LedgerEntry>
        get() {
            val byTab = when (selectedTab) {
                FilterTab.ALL -> entries
                FilterTab.INCOME -> entries.filter { it.type == EntryType.INCOME }
                FilterTab.EXPENSE -> entries.filter { it.type == EntryType.EXPENSE }
                FilterTab.UDHAAR -> entries.filter { it.type == EntryType.UDHAAR }
            }
            val query = searchQuery.trim().lowercase(Locale.ROOT)
            if (query.isEmpty()) return byTab
            return byTab.filter { entry ->
                entry.title.lowercase(Locale.ROOT).contains(query) ||
                    entry.category.label.lowercase(Locale.ROOT).contains(query) ||
                    entry.type.label.lowercase(Locale.ROOT).contains(query) ||
                    formatRupeesPlain(entry.amount).contains(query)
            }
        }
}

private val IndianLocale: Locale = Locale.Builder().setLanguage("en").setRegion("IN").build()

fun formatRupees(amount: Double, showSign: Boolean = false, prefixSign: String = ""): String {
    val absValue = kotlin.math.abs(amount)
    val integerPart = absValue.toLong()
    val hasFraction = kotlin.math.abs(absValue - integerPart) >= 0.005

    val formattedInt = formatIndianNumber(integerPart)
    val numberText = if (hasFraction) {
        val decimals = DecimalFormat(".00", DecimalFormatSymbols(IndianLocale)).format(absValue - integerPart)
        "$formattedInt$decimals"
    } else {
        formattedInt
    }

    val sign = when {
        showSign && prefixSign.isNotEmpty() -> prefixSign
        amount < 0 -> "-"
        else -> ""
    }
    return "${sign}₹$numberText"
}

private fun formatIndianNumber(value: Long): String {
    val digits = value.toString()
    if (digits.length <= 3) return digits
    val lastThree = digits.takeLast(3)
    val remaining = digits.dropLast(3)
    val grouped = StringBuilder()
    var count = 0
    for (i in remaining.length - 1 downTo 0) {
        grouped.append(remaining[i])
        count++
        if (count == 2 && i != 0) {
            grouped.append(',')
            count = 0
        }
    }
    return "${grouped.reverse()},$lastThree"
}

private fun formatRupeesPlain(amount: Double): String {
    return if (amount % 1.0 == 0.0) amount.toLong().toString() else String.format(Locale.ROOT, "%.2f", amount)
}

fun formatEntryDate(timestampMillis: Long): String {
    val sdf = SimpleDateFormat("dd MMM • hh:mm a", IndianLocale)
    return sdf.format(Date(timestampMillis))
}

val AppWalletIcon: ImageVector = Icons.Rounded.AccountBalanceWallet