package com.unbound.jarvis

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.speech.tts.TextToSpeech
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.unbound.jarvis.data.*
import com.unbound.jarvis.network.ChatClient
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.UUID

private val Gold = Color(0xFFD6AE55)
private val Black = Color(0xFF080808)
private val Panel = Color(0xFF171717)
private val Muted = Color(0xFF9A9A9A)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { JarvisApp() }
    }
}

@Composable
private fun JarvisApp() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val store = remember { ProviderStore(context) }
    val client = remember { ChatClient() }
    var providers by remember { mutableStateOf<List<Provider>>(emptyList()) }
    var messages by remember { mutableStateOf(listOf<ChatMessage>()) }
    var input by remember { mutableStateOf("") }
    var selectedProviderId by remember { mutableStateOf("") }
    var selectedModel by remember { mutableStateOf("") }
    var page by remember { mutableStateOf("chat") }
    var menu by remember { mutableStateOf(false) }
    var modelMenu by remember { mutableStateOf(false) }
    var attachmentMenu by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    var status by remember { mutableStateOf("") }
    var toast by remember { mutableStateOf("") }
    var showProviderDialog by remember { mutableStateOf(false) }
    var editingProvider by remember { mutableStateOf<Provider?>(null) }
    var pendingAttachment by remember { mutableStateOf("") }
    val snackbar = remember { SnackbarHostState() }

    LaunchedEffect(Unit) {
        providers = store.load()
        selectedProviderId = providers.firstOrNull()?.id.orEmpty()
        selectedModel = providers.firstOrNull()?.models?.firstOrNull().orEmpty()
    }
    val selectedProvider = providers.firstOrNull { it.id == selectedProviderId }
    val vibrator = remember {
        context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
    }
    val tts = remember {
        TextToSpeech(context) { }
    }
    DisposableEffect(Unit) { onDispose { tts.shutdown() } }

    val gallery = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
        if (uri != null) {
            pendingAttachment = uri.toString()
            input = (input + "\n[Attached image: ${uri.lastPathSegment ?: "image"}]").trim()
        }
    }
    val filePicker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri: Uri? ->
        if (uri != null) {
            context.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            pendingAttachment = uri.toString()
            input = (input + "\n[Attached file: ${uri.lastPathSegment ?: "document"}]").trim()
        }
    }
    val camera = rememberLauncherForActivityResult(ActivityResultContracts.TakePicturePreview()) { bitmap ->
        if (bitmap != null) {
            input = (input + "\n[Camera photo captured; image upload requires a vision-capable endpoint]").trim()
            toast = "Photo captured"
        }
    }

    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = Gold, onPrimary = Black, background = Black, surface = Panel,
            onBackground = Color.White, onSurface = Color.White
        )
    ) {
        Scaffold(
            containerColor = Black,
            snackbarHost = { SnackbarHost(snackbar) },
            topBar = {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(Black)
                        .heightIn(min = 58.dp)
                        .padding(horizontal = 12.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        "JARVIS",
                        color = Gold,
                        fontSize = 21.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.align(Alignment.CenterStart)
                    )
                    Box(modifier = Modifier.align(Alignment.Center)) {
                        Text(
                            text = selectedModel.ifBlank { "Select model" } +
                                selectedProvider?.let { " · ${it.name}" }.orEmpty(),
                            color = Color.White,
                            modifier = Modifier
                                .clickable { modelMenu = true }
                                .padding(horizontal = 10.dp, vertical = 8.dp),
                            maxLines = 1
                        )
                        DropdownMenu(
                            expanded = modelMenu,
                            onDismissRequest = { modelMenu = false }
                        ) {
                            providers.filter { it.enabled }.forEach { p ->
                                p.models.forEach { model ->
                                    DropdownMenuItem(
                                        text = { Text("${p.name} / $model") },
                                        onClick = {
                                            selectedProviderId = p.id
                                            selectedModel = model
                                            modelMenu = false
                                        }
                                    )
                                }
                            }
                            if (providers.isEmpty()) {
                                DropdownMenuItem(
                                    text = { Text("Add a provider in Settings") },
                                    onClick = {
                                        page = "settings"
                                        modelMenu = false
                                    }
                                )
                            }
                        }
                    }
                    Box(modifier = Modifier.align(Alignment.CenterEnd)) {
                        IconButton(onClick = { menu = true }) {
                            Icon(Icons.Default.MoreVert, "Menu", tint = Gold)
                        }
                        DropdownMenu(
                            expanded = menu,
                            onDismissRequest = { menu = false }
                        ) {
                            DropdownMenuItem(
                                text = { Text("New chat") },
                                leadingIcon = { Icon(Icons.Default.Add, null) },
                                onClick = {
                                    messages = emptyList()
                                    menu = false
                                    page = "chat"
                                }
                            )
                            DropdownMenuItem(
                                text = { Text("Settings") },
                                leadingIcon = { Icon(Icons.Default.Settings, null) },
                                onClick = {
                                    page = "settings"
                                    menu = false
                                }
                            )
                        }
                    }
                }
            },
            bottomBar = {
                if (page == "chat") {
                    Column(Modifier.fillMaxWidth().background(Black).padding(horizontal = 10.dp, vertical = 8.dp)) {
                        Row(verticalAlignment = Alignment.Bottom, modifier = Modifier.fillMaxWidth()) {
                            Box {
                                IconButton(onClick = { attachmentMenu = true }) {
                                    Icon(Icons.Default.AddCircleOutline, "Attach", tint = Gold)
                                }
                                DropdownMenu(expanded = attachmentMenu, onDismissRequest = { attachmentMenu = false }) {
                                    DropdownMenuItem(text = { Text("Photos") }, leadingIcon = { Icon(Icons.Default.Image, null) }, onClick = {
                                        attachmentMenu = false; gallery.launch("image/*")
                                    })
                                    DropdownMenuItem(text = { Text("Camera") }, leadingIcon = { Icon(Icons.Default.CameraAlt, null) }, onClick = {
                                        attachmentMenu = false; camera.launch(null)
                                    })
                                    DropdownMenuItem(text = { Text("Files") }, leadingIcon = { Icon(Icons.Default.AttachFile, null) }, onClick = {
                                        attachmentMenu = false; filePicker.launch(arrayOf("*/*"))
                                    })
                                }
                            }
                            BasicTextField(
                                value = input, onValueChange = { input = it },
                                modifier = Modifier.weight(1f).background(Panel, RoundedCornerShape(22.dp)).padding(horizontal = 16.dp, vertical = 14.dp),
                                textStyle = androidx.compose.ui.text.TextStyle(color = Color.White, fontSize = 15.sp),
                                cursorBrush = androidx.compose.ui.graphics.SolidColor(Gold),
                                decorationBox = { inner ->
                                    Box {
                                        if (input.isEmpty()) Text("Message JARVIS...", color = Muted)
                                        inner()
                                    }
                                }
                            )
                            IconButton(
                                enabled = input.isNotBlank() && !busy,
                                onClick = {
                                    val question = input.trim()
                                    if (question.isNotEmpty()) {
                                        input = ""
                                        messages = messages + ChatMessage(UUID.randomUUID().toString(), "user", question)
                                        busy = true
                                        status = "Thinking..."
                                        try { vibrator.vibrate(VibrationEffect.createOneShot(25, VibrationEffect.DEFAULT_AMPLITUDE)) } catch (_: Exception) {}
                                        scope.launch {
                                            val history = messages.map { it.role to it.content }
                                            val startProvider = providers.indexOfFirst { it.id == selectedProviderId }.coerceAtLeast(0)
                                            var answer: String? = null
                                            var usedProvider: Provider? = null
                                            var usedModel = selectedModel
                                            var failure = ""
                                            val candidates = providers.filter { it.enabled && it.apiKeys.isNotEmpty() && it.models.isNotEmpty() }
                                            val orderedProviders = if (candidates.isEmpty()) emptyList() else {
                                                val idx = candidates.indexOfFirst { it.id == selectedProviderId }.coerceAtLeast(0)
                                                candidates.drop(idx) + candidates.take(idx)
                                            }
                                            withContext(Dispatchers.IO) {
                                                outer@ for (p in orderedProviders) {
                                                    val models = if (p.id == selectedProviderId && selectedModel in p.models) listOf(selectedModel) + p.models.filterNot { it == selectedModel } else p.models
                                                    val keyOrder = if (p.strategy == "ROUND_ROBIN") {
                                                        val rotate = (System.currentTimeMillis() % p.apiKeys.size).toInt()
                                                        p.apiKeys.indices.map { (it + rotate) % p.apiKeys.size }
                                                    } else p.apiKeys.indices.toList()
                                                    for (model in models) {
                                                        for (keyIndex in keyOrder) {
                                                            try {
                                                                answer = client.complete(p, model, p.apiKeys[keyIndex], history)
                                                                usedProvider = p; usedModel = model
                                                                break@outer
                                                            } catch (e: Exception) {
                                                                failure = e.message ?: "Request failed"
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                            if (answer != null && usedProvider != null) {
                                                val previousProvider = selectedProviderId
                                                val previousModel = selectedModel
                                                selectedProviderId = usedProvider!!.id
                                                selectedModel = usedModel
                                                if (previousProvider != selectedProviderId || previousModel != usedModel) {
                                                    toast = "Switched to ${usedProvider!!.name} · $usedModel"
                                                }
                                                messages = messages + ChatMessage(UUID.randomUUID().toString(), "assistant", answer!!, providerName = usedProvider!!.name, modelName = usedModel)
                                                status = ""
                                            } else {
                                                status = ""
                                                messages = messages + ChatMessage(UUID.randomUUID().toString(), "assistant", "I couldn't get a response. $failure")
                                            }
                                            busy = false
                                        }
                                    }
                                }
                            ) { Icon(Icons.AutoMirrored.Filled.Send, "Send", tint = Gold) }
                        }
                        if (pendingAttachment.isNotBlank()) Text("Attachment selected: ${pendingAttachment.substringAfterLast('/')}", color = Muted, fontSize = 11.sp)
                    }
                }
            }
        ) { padding ->
            if (page == "chat") {
                Column(Modifier.fillMaxSize().padding(padding)) {
                    if (toast.isNotBlank()) {
                        LaunchedEffect(toast) {
                            snackbar.showSnackbar(toast)
                            toast = ""
                        }
                    }
                    if (messages.isEmpty()) {
                        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Text("J", color = Gold, fontSize = 62.sp, fontWeight = FontWeight.Light)
                                Text("How can I help you today?", color = Color.White, fontSize = 20.sp)
                                Text("Connect an API provider in Settings to begin.", color = Muted, fontSize = 13.sp)
                            }
                        }
                    } else {
                        LazyColumn(
                            modifier = Modifier.weight(1f).fillMaxWidth().padding(horizontal = 14.dp),
                            reverseLayout = false,
                            contentPadding = PaddingValues(vertical = 14.dp),
                            verticalArrangement = Arrangement.spacedBy(14.dp)
                        ) {
                            items(messages, key = { it.id }) { msg ->
                                MessageBubble(msg) {
                                    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                                    clipboard.setPrimaryClip(ClipData.newPlainText("JARVIS response", msg.content))
                                    toast = "Copied"
                                }
                            }
                            if (busy) item { Text(status, color = Gold, modifier = Modifier.padding(8.dp)) }
                        }
                    }
                }
            } else {
                SettingsScreen(
                    providers = providers,
                    onAdd = { editingProvider = null; showProviderDialog = true },
                    onEdit = { editingProvider = it; showProviderDialog = true },
                    onDelete = { p ->
                        providers = providers.filterNot { it.id == p.id }
                        scope.launch {
                            runCatching { store.save(providers) }
                                .onFailure { toast = "Could not save provider settings: ${it.message}" }
                        }
                    },
                    onBack = { page = "chat" }
                )
            }
        }

        if (showProviderDialog) {
            ProviderDialog(editingProvider, onDismiss = { showProviderDialog = false }) { p ->
                providers = if (providers.any { it.id == p.id }) providers.map { if (it.id == p.id) p else it } else providers + p
                scope.launch {
                    runCatching { store.save(providers) }
                        .onFailure { toast = "Could not save provider settings: ${it.message}" }
                }
                if (selectedProviderId.isBlank()) {
                    selectedProviderId = p.id
                    selectedModel = p.models.firstOrNull().orEmpty()
                }
                showProviderDialog = false
            }
        }
    }
}

@Composable
private fun MessageBubble(message: ChatMessage, onCopy: () -> Unit) {
    val context = LocalContext.current
    val tts = remember { TextToSpeech(context) { } }
    DisposableEffect(Unit) { onDispose { tts.shutdown() } }
    val user = message.role == "user"
    Column(Modifier.fillMaxWidth(), horizontalAlignment = if (user) Alignment.End else Alignment.Start) {
        Surface(color = if (user) Color(0xFF28231A) else Panel, shape = RoundedCornerShape(18.dp)) {
            Text(message.content, color = Color.White, modifier = Modifier.padding(14.dp), fontSize = 15.sp)
        }
        if (!user) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onCopy) { Icon(Icons.Default.ContentCopy, "Copy", tint = Muted, modifier = Modifier.size(18.dp)) }
                IconButton(onClick = { tts.speak(message.content, TextToSpeech.QUEUE_FLUSH, null, "jarvis-${message.id}") }) {
                    Icon(Icons.Default.VolumeUp, "Speak", tint = Muted, modifier = Modifier.size(19.dp))
                }
                message.providerName?.let { Text("$it · ${message.modelName.orEmpty()}", color = Muted, fontSize = 10.sp) }
            }
        }
    }
}

@Composable
private fun SettingsScreen(
    providers: List<Provider>,
    onAdd: () -> Unit,
    onEdit: (Provider) -> Unit,
    onDelete: (Provider) -> Unit,
    onBack: () -> Unit
) {
    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, "Back", tint = Gold) }
            Text("Settings", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        }
        Card(colors = CardDefaults.cardColors(containerColor = Panel), modifier = Modifier.fillMaxWidth().padding(top = 14.dp)) {
            Column(Modifier.padding(16.dp)) {
                Text("API Setup", color = Gold, fontWeight = FontWeight.Bold, fontSize = 18.sp)
                Text("Add OpenAI-compatible providers and configure API keys and models.", color = Muted, fontSize = 12.sp)
                Button(onClick = onAdd, modifier = Modifier.fillMaxWidth().padding(top = 12.dp)) {
                    Icon(Icons.Default.Add, null); Spacer(Modifier.width(8.dp)); Text("Add provider")
                }
            }
        }
        LazyColumn(Modifier.padding(top = 12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            items(providers, key = { it.id }) { p ->
                Card(colors = CardDefaults.cardColors(containerColor = Panel), modifier = Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(14.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(p.name, color = Color.White, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                            Text(p.strategy.replace("_", " "), color = Gold, fontSize = 11.sp)
                            IconButton(onClick = { onEdit(p) }) { Icon(Icons.Default.Edit, null, tint = Gold) }
                            IconButton(onClick = { onDelete(p) }) { Icon(Icons.Default.Delete, null, tint = Color(0xFFE57373)) }
                        }
                        Text(p.baseUrl, color = Muted, fontSize = 11.sp)
                        Text("${p.apiKeys.size} API key(s) · ${p.models.size} model(s)", color = Muted, fontSize = 12.sp)
                    }
                }
            }
        }
    }
}

@Composable
private fun ProviderDialog(existing: Provider?, onDismiss: () -> Unit, onSave: (Provider) -> Unit) {
    var name by remember(existing) { mutableStateOf(existing?.name.orEmpty()) }
    var url by remember(existing) { mutableStateOf(existing?.baseUrl.orEmpty()) }
    var keys by remember(existing) { mutableStateOf(existing?.apiKeys?.joinToString("\n").orEmpty()) }
    var models by remember(existing) { mutableStateOf(existing?.models?.joinToString("\n").orEmpty()) }
    var strategy by remember(existing) { mutableStateOf(existing?.strategy ?: "FAILOVER") }
    var error by remember { mutableStateOf("") }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(if (existing == null) "Add provider" else "Edit provider") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(name, { name = it }, label = { Text("Provider name") }, singleLine = true)
                OutlinedTextField(url, { url = it }, label = { Text("Base URL (OpenAI-compatible)") }, singleLine = true)
                OutlinedTextField(keys, { keys = it }, label = { Text("API keys (one per line)") }, minLines = 2)
                OutlinedTextField(models, { models = it }, label = { Text("Models (one per line)") }, minLines = 2)
                Text("Key strategy", color = Gold)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    FilterChip(selected = strategy == "ROUND_ROBIN", onClick = { strategy = "ROUND_ROBIN" }, label = { Text("Round Robin") })
                    Spacer(Modifier.width(8.dp))
                    FilterChip(selected = strategy == "FAILOVER", onClick = { strategy = "FAILOVER" }, label = { Text("Sequential Failover") })
                }
                if (error.isNotBlank()) Text(error, color = Color(0xFFFF7777), fontSize = 12.sp)
            }
        },
        confirmButton = {
            TextButton(onClick = {
                val parsedKeys = keys.lines().map { it.trim() }.filter { it.isNotBlank() }
                val parsedModels = models.lines().map { it.trim() }.filter { it.isNotBlank() }
                when {
                    name.isBlank() -> error = "Provider name is required."
                    !url.trim().startsWith("https://") -> error = "Use a valid HTTPS base URL."
                    parsedKeys.isEmpty() -> error = "Add at least one API key."
                    parsedModels.isEmpty() -> error = "Add at least one model."
                    else -> onSave(Provider(existing?.id ?: UUID.randomUUID().toString(), name.trim(), url.trim().trimEnd('/'), parsedKeys, parsedModels, strategy))
                }
            }) { Text("Save", color = Gold) }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Cancel") } }
    )
}
