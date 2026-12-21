package com.unboundforge.goldledger.data

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

class LedgerRepository(context: Context) {

    private val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun loadEntries(): List<LedgerEntry> {
        if (!prefs.contains(KEY_INITIALIZED)) {
            val seeded = defaultSeedEntries()
            saveEntries(seeded)
            prefs.edit().putBoolean(KEY_INITIALIZED, true).apply()
            return seeded
        }

        val rawJson = prefs.getString(KEY_ENTRIES, null) ?: return emptyList()
        return runCatching {
            val array = JSONArray(rawJson)
            buildList(array.length()) {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val id = obj.optString("id")
                    if (id.isBlank()) continue
                    val type = EntryType.fromName(obj.optString("type"))
                    val amount = obj.optDouble("amount", 0.0)
                    if (amount <= 0.0) continue
                    val title = obj.optString("title", "").ifBlank { type.label }
                    val category = EntryCategory.fromName(obj.optString("category"))
                    val timestamp = obj.optLong("timestampMillis", System.currentTimeMillis())
                    add(
                        LedgerEntry(
                            id = id,
                            type = type,
                            amount = amount,
                            title = title,
                            category = category,
                            timestampMillis = timestamp
                        )
                    )
                }
            }.sortedByDescending { it.timestampMillis }
        }.getOrDefault(emptyList())
    }

    fun saveEntries(entries: List<LedgerEntry>) {
        val array = JSONArray()
        entries.forEach { entry ->
            val obj = JSONObject().apply {
                put("id", entry.id)
                put("type", entry.type.name)
                put("amount", entry.amount)
                put("title", entry.title)
                put("category", entry.category.name)
                put("timestampMillis", entry.timestampMillis)
            }
            array.put(obj)
        }
        prefs.edit()
            .putString(KEY_ENTRIES, array.toString())
            .putBoolean(KEY_INITIALIZED, true)
            .apply()
    }

    private fun defaultSeedEntries(): List<LedgerEntry> {
        val now = System.currentTimeMillis()
        val hour = 3_600_000L
        return listOf(
            LedgerEntry(
                type = EntryType.INCOME,
                amount = 65000.0,
                title = "Monthly Salary",
                category = EntryCategory.SALARY,
                timestampMillis = now - 2 * hour
            ),
            LedgerEntry(
                type = EntryType.UDHAAR,
                amount = 4500.0,
                title = "Rahul Sharma",
                category = EntryCategory.UDHAAR,
                timestampMillis = now - 7 * hour
            ),
            LedgerEntry(
                type = EntryType.EXPENSE,
                amount = 1850.0,
                title = "Luxury Dinner & Lounge",
                category = EntryCategory.FOOD,
                timestampMillis = now - 26 * hour
            ),
            LedgerEntry(
                type = EntryType.EXPENSE,
                amount = 2400.0,
                title = "Electricity & Fiber Bill",
                category = EntryCategory.BILLS,
                timestampMillis = now - 50 * hour
            )
        )
    }

    companion object {
        private const val PREFS_NAME = "gold_ledger_storage"
        private const val KEY_ENTRIES = "ledger_entries_json"
        private const val KEY_INITIALIZED = "ledger_initialized"
    }
}