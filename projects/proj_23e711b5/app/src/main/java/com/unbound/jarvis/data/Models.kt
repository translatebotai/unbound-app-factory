package com.unbound.jarvis.data

import kotlinx.serialization.Serializable

@Serializable
data class Provider(
    val id: String,
    val name: String,
    val baseUrl: String,
    val apiKeys: List<String>,
    val models: List<String>,
    val strategy: String = "FAILOVER",
    val enabled: Boolean = true
)

@Serializable
data class ChatMessage(
    val id: String,
    val role: String,
    val content: String,
    val timestamp: Long = System.currentTimeMillis(),
    val providerName: String? = null,
    val modelName: String? = null
)
