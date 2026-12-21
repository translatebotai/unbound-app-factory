package com.goldledger.app.data

import android.content.Context
import com.goldledger.app.model.EntryType
import com.goldledger.app.model.LedgerEntry
import org.json.JSONArray
import org.json.JSONObject

class LedgerStorage(context: Context) {
    private val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun loadEntries(): List<LedgerEntry> {
        val hasSeeded = prefs.getBoolean(KEY_HAS_SEEDED, false)
        if (!hasSeeded) {
            val seed = createInitialEntries()
            saveEntries(seed)
            prefs.edit().putBoolean(KEY_HAS_SEEDED, true).apply()
            return seed
        }

        val raw = prefs.getString(KEY_ENTRIES, null) ?: return emptyList()
        return runCatching {
            val jsonArray = JSONArray(raw)
            buildList {
                for (i in 0 until jsonArray.length()) {
                    val obj = jsonArray.getJSONObject(i)
                    val typeName = obj.optString("type", EntryType.EXPENSE.name)
                    val type = EntryType.entries.firstOrNull { it.name == typeName }
                        ?: EntryType.EXPENSE
                    add(
                        LedgerEntry(
                            id = obj.getString("id"),
                            type = type,
                            amount = obj.getDouble("amount"),
                            title = obj.optString("title", ""),
                            category = obj.optString("category", "Other"),
                            timestampMillis = obj.optLong("timestampMillis", System.currentTimeMillis()),
                            isSettled = obj.optBoolean("isSettled", false)
                        )
                    )
                }
            }.sortedByDescending { it.timestampMillis }
        }.getOrDefault(emptyList())
    }

    fun saveEntries(entries: List<LedgerEntry>) {
        val jsonArray = JSONArray()
        entries.forEach { entry ->
            val obj = JSONObject().apply {
                put("id", entry.id)
                put("type", entry.type.name)
                put("amount", entry.amount)
                put("title", entry.title)
                put("category", entry.category)
                put("timestampMillis", entry.timestampMillis)
                put("isSettled", entry.isSettled)
            }
            jsonArray.put(obj)
        }
        prefs.edit().putString(KEY_ENTRIES, jsonArray.toString()).apply()
    }

    private fun createInitialEntries(): List<LedgerEntry> {
        val now = System.currentTimeMillis()
        val hour = 3_600_000L
        return listOf(
            LedgerEntry(
                type = EntryType.INCOME,
                amount = 65000.0,
                title = "Monthly Salary Credit",
                category = "Salary",
                timestampMillis = now - 2 * hour
            ),
            LedgerEntry(
                type = EntryType.UDHAAR,
                amount = 5000.0,
                title = "Rohan Sharma",
                category = "Friend",
                timestampMillis = now - 9 * hour,
                isSettled = false
            ),
            LedgerEntry(
                type = EntryType.EXPENSE,
                amount = 1850.0,
                title = "Dinner at Taj Terrace",
                category = "Food",
                timestampMillis = now - 22 * hour
            ),
            LedgerEntry(
                type = EntryType.EXPENSE,
                amount = 3200.0,
                title = "Electricity & Fiber Bill",
                category = "Bills",
                timestampMillis = now - 48 * hour
            )
        )
    }

    companion object {
        private const val PREFS_NAME = "gold_ledger_prefs"
        private const val KEY_ENTRIES = "ledger_entries_json"
        private const val KEY_HAS_SEEDED = "has_seeded_initial"
    }
}