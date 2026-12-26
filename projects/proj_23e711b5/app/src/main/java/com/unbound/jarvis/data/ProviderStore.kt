package com.unbound.jarvis.data

import android.content.Context
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.first
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

private val Context.dataStore by preferencesDataStore("jarvis_settings")

class ProviderStore(private val context: Context) {
    private val key = stringPreferencesKey("providers")
    private val json = Json { ignoreUnknownKeys = true }

    suspend fun load(): List<Provider> {
        val raw = context.dataStore.data.first()[key] ?: return emptyList()
        return runCatching { json.decodeFromString<List<Provider>>(raw) }.getOrDefault(emptyList())
    }

    suspend fun save(items: List<Provider>) {
        context.dataStore.edit { it[key] = json.encodeToString(items) }
    }
}
