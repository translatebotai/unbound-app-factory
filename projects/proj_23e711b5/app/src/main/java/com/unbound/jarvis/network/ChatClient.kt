package com.unbound.jarvis.network

import com.unbound.jarvis.data.Provider
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit

data class Completion(val text: String, val provider: Provider, val model: String, val keyIndex: Int)

class ChatClient {
    private val client = OkHttpClient.Builder()
        .connectTimeout(25, TimeUnit.SECONDS)
        .readTimeout(120, TimeUnit.SECONDS)
        .writeTimeout(30, TimeUnit.SECONDS)
        .build()

    fun complete(provider: Provider, model: String, apiKey: String, messages: List<Pair<String, String>>): String {
        val base = provider.baseUrl.trim().trimEnd('/')
        require(base.startsWith("https://")) { "Provider URL must use HTTPS." }
        val endpoint = if (base.endsWith("/chat/completions")) base else "$base/chat/completions"
        val bodyMessages = JSONArray()
        messages.forEach { (role, content) ->
            bodyMessages.put(JSONObject().put("role", role).put("content", content))
        }
        val payload = JSONObject()
            .put("model", model)
            .put("messages", bodyMessages)
            .put("stream", false)
        val request = Request.Builder()
            .url(endpoint)
            .header("Authorization", "Bearer $apiKey")
            .header("Content-Type", "application/json")
            .post(payload.toString().toRequestBody("application/json; charset=utf-8".toMediaType()))
            .build()
        client.newCall(request).execute().use { response ->
            val text = response.body?.string().orEmpty()
            if (!response.isSuccessful) {
                val detail = runCatching { JSONObject(text).optJSONObject("error")?.optString("message") }.getOrNull()
                throw IllegalStateException(detail?.takeIf { it.isNotBlank() } ?: "HTTP ${response.code}: ${text.take(240)}")
            }
            val root = JSONObject(text)
            return root.getJSONArray("choices").getJSONObject(0)
                .getJSONObject("message").getString("content")
        }
    }
}
