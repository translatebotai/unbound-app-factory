package com.unbound.forge

import android.content.Context
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.content.ClipData
import android.content.ClipboardManager
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Backspace
import androidx.compose.material.icons.filled.Calculate
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.SwapVert
import androidx.compose.material.icons.filled.VolumeUp
import androidx.compose.material.icons.filled.VolumeOff
import androidx.compose.material.icons.filled.Science
import androidx.compose.material.icons.filled.SyncAlt
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.json.JSONArray
import org.json.JSONObject
import java.text.DecimalFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.*

private val Bg = Color(0xFF080808)
private val Surface = Color(0xFF111111)
private val Surface2 = Color(0xFF191919)
private val Gold = Color(0xFFD9AE58)
private val GoldLight = Color(0xFFF0CE83)
private val Muted = Color(0xFF777777)
private val Border = Color(0xFF292929)

private enum class AppTab(val title: String) {
    Calculator("Calculator"), Scientific("Scientific"), History("History"), Convert("Convert")
}

private data class HistoryEntry(val expression: String, val result: String, val timestamp: Long)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = android.graphics.Color.rgb(8, 8, 8)
        window.navigationBarColor = android.graphics.Color.rgb(8, 8, 8)
        window.decorView.systemUiVisibility = 0
        setContent { UnboundForgeApp() }
    }
}

@Composable
private fun UnboundForgeApp() {
    val context = LocalContext.current
    val prefs = remember { context.getSharedPreferences("unbound_forge", Context.MODE_PRIVATE) }
    var tab by remember { mutableStateOf(AppTab.Calculator) }
    var expression by remember { mutableStateOf("") }
    var result by remember { mutableStateOf("0") }
    var justEvaluated by remember { mutableStateOf(false) }
    var angleMode by remember { mutableStateOf("DEG") }
    var soundOn by remember { mutableStateOf(prefs.getBoolean("sound", true)) }
    var hapticOn by remember { mutableStateOf(prefs.getBoolean("haptic", true)) }
    var history by remember {
        mutableStateOf(loadHistory(prefs.getString("history", "[]") ?: "[]"))
    }

    fun feedback() {
        if (hapticOn) {
            try {
                val vibrator = if (android.os.Build.VERSION.SDK_INT >= 31) {
                    (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
                } else {
                    @Suppress("DEPRECATION")
                    context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                }
                if (android.os.Build.VERSION.SDK_INT >= 26) {
                    vibrator.vibrate(VibrationEffect.createOneShot(18, 65))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(18)
                }
            } catch (_: Exception) { }
        }
        if (soundOn) {
            try {
                val tone = android.media.ToneGenerator(android.media.AudioManager.STREAM_SYSTEM, 16)
                tone.startTone(android.media.ToneGenerator.TONE_PROP_BEEP, 35)
                tone.release()
            } catch (_: Exception) { }
        }
    }

    fun saveHistory() {
        val array = JSONArray()
        history.forEach {
            array.put(JSONObject().put("expression", it.expression).put("result", it.result).put("timestamp", it.timestamp))
        }
        prefs.edit().putString("history", array.toString()).apply()
    }

    fun addHistory(expr: String, value: String) {
        history = listOf(HistoryEntry(expr, value, System.currentTimeMillis())) + history
        if (history.size > 250) history = history.take(250)
        saveHistory()
    }

    fun calculate() {
        if (expression.isBlank()) return
        try {
            val value = ExpressionParser(expression, angleMode == "DEG").parse()
            if (!value.isFinite()) throw IllegalArgumentException("Invalid result")
            val formatted = formatNumber(value)
            addHistory(expression, formatted)
            result = formatted
            expression = formatted
            justEvaluated = true
        } catch (e: Exception) {
            Toast.makeText(context, e.message ?: "Invalid expression", Toast.LENGTH_SHORT).show()
        }
    }

    fun input(value: String) {
        feedback()
        if (value == "SIGN") {
            if (expression.isNotBlank()) {
                expression = if (expression.startsWith("-(") && expression.endsWith(")")) {
                    expression.substring(2, expression.length - 1)
                } else "-($expression)"
                justEvaluated = false
                try {
                    result = formatNumber(ExpressionParser(expression, angleMode == "DEG").parse())
                } catch (_: Exception) { }
            }
            return
        }
        if (justEvaluated && (value.firstOrNull()?.isDigit() == true || value == "." || value == "π")) {
            expression = ""
        }
        justEvaluated = false
        expression += value
        try {
            if (expression.isNotBlank() && expression.last() !in "+−×÷^(") {
                val preview = ExpressionParser(expression.replace("×", "*").replace("÷", "/").replace("−", "-"), angleMode == "DEG").parse()
                result = formatNumber(preview)
            }
        } catch (_: Exception) { }
    }

    fun clearAll() {
        feedback()
        expression = ""
        result = "0"
        justEvaluated = false
    }

    fun backspace() {
        feedback()
        if (expression.isNotEmpty()) expression = expression.dropLast(1)
        justEvaluated = false
        if (expression.isBlank()) result = "0"
    }

    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = Gold, onPrimary = Color.Black, background = Bg,
            surface = Surface, onSurface = Color.White, secondary = GoldLight
        )
    ) {
        Column(
            Modifier.fillMaxSize().background(Bg)
                .padding(top = 8.dp, bottom = 4.dp, start = 16.dp, end = 16.dp)
        ) {
            Header(soundOn) {
                soundOn = !soundOn
                prefs.edit().putBoolean("sound", soundOn).apply()
                feedback()
            }
            Spacer(Modifier.height(12.dp))
            TabBar(tab) { tab = it; feedback() }
            Spacer(Modifier.height(12.dp))
            when (tab) {
                AppTab.Calculator -> CalculatorScreen(
                    expression, result, onInput = ::input, onClear = ::clearAll,
                    onBackspace = ::backspace, onCalculate = ::calculate, onCopy = {
                        copyText(context, result)
                    }
                )
                AppTab.Scientific -> ScientificScreen(
                    expression, result, angleMode,
                    onAngle = { angleMode = if (angleMode == "DEG") "RAD" else "DEG"; feedback() },
                    onInput = ::input, onClear = ::clearAll, onBackspace = ::backspace,
                    onCalculate = ::calculate, onCopy = { copyText(context, result) }
                )
                AppTab.History -> HistoryScreen(
                    history,
                    onUse = { entry -> expression = entry.expression; result = entry.result; justEvaluated = false; tab = AppTab.Calculator },
                    onCopy = { copyText(context, it) },
                    onDelete = { entry -> history = history.filterNot { it.timestamp == entry.timestamp }; saveHistory() },
                    onClear = { history = emptyList(); saveHistory() }
                )
                AppTab.Convert -> ConverterScreen(onFeedback = ::feedback, onCopy = { copyText(context, it) })
            }
            Spacer(Modifier.height(8.dp))
            Footer()
        }
    }
}

@Composable
private fun Header(soundOn: Boolean, onSound: () -> Unit) {
    Row(Modifier.fillMaxWidth().height(66.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(
            Modifier.size(48.dp).clip(RoundedCornerShape(15.dp))
                .border(1.dp, Gold, RoundedCornerShape(15.dp)),
            contentAlignment = Alignment.Center
        ) { Text("U", color = Gold, fontSize = 27.sp, fontWeight = FontWeight.Bold) }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Row {
                Text("UNBOUND ", color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
                Text("FORGE", color = Gold, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
            }
            Spacer(Modifier.height(3.dp))
            Text("S M A R T   C A L C U L A T O R", color = Muted, fontSize = 9.sp)
        }
        IconButton(
            onClick = onSound,
            modifier = Modifier.size(48.dp).clip(RoundedCornerShape(14.dp))
                .background(Surface).border(1.dp, Border, RoundedCornerShape(14.dp))
        ) {
            Icon(if (soundOn) Icons.Default.VolumeUp else Icons.Default.VolumeOff, null, tint = Gold)
        }
    }
}

@Composable
private fun TabBar(selected: AppTab, onSelect: (AppTab) -> Unit) {
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp))
            .background(Surface).border(1.dp, Border, RoundedCornerShape(16.dp)).padding(5.dp),
        horizontalArrangement = Arrangement.spacedBy(3.dp)
    ) {
        AppTab.entries.forEach { item ->
            Box(
                Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(12.dp))
                    .background(if (selected == item) Color(0xFF292216) else Color.Transparent)
                    .clickable { onSelect(item) },
                contentAlignment = Alignment.Center
            ) {
                Text(item.title, color = if (selected == item) GoldLight else Muted,
                    fontSize = 11.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
            }
        }
    }
}

@Composable
private fun CalculatorScreen(
    expression: String, result: String, onInput: (String) -> Unit,
    onClear: () -> Unit, onBackspace: () -> Unit, onCalculate: () -> Unit, onCopy: () -> Unit
) {
    Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        DisplayCard(expression, result, "STANDARD", onCopy, Modifier.weight(0.25f))
        val keys = listOf(
            listOf("AC", "⌫", "%", "÷"),
            listOf("7", "8", "9", "×"),
            listOf("4", "5", "6", "−"),
            listOf("1", "2", "3", "+"),
            listOf("+/−", "0", ".", "=")
        )
        Column(Modifier.weight(0.75f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            keys.forEach { row ->
                Row(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    row.forEach { key ->
                        KeyButton(key, Modifier.weight(1f).fillMaxHeight()) {
                            when (key) {
                                "AC" -> onClear()
                                "⌫" -> onBackspace()
                                "=" -> onCalculate()
                                "+/−" -> onInput("SIGN")
                                else -> onInput(key)
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun DisplayCard(expression: String, result: String, label: String, onCopy: () -> Unit, modifier: Modifier = Modifier) {
    Column(
        modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp))
            .background(Surface).border(1.dp, Border, RoundedCornerShape(22.dp)).padding(18.dp),
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text(label, color = Muted, fontSize = 10.sp, letterSpacing = 2.sp)
            Text("COPY ↗", color = Gold, fontSize = 10.sp, fontWeight = FontWeight.Bold,
                modifier = Modifier.clickable { onCopy() }.padding(5.dp))
        }
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.End) {
            Text(expression.ifBlank { " " }, color = Muted, fontSize = 17.sp,
                maxLines = 1, overflow = TextOverflow.Ellipsis, textAlign = TextAlign.End)
            Spacer(Modifier.height(5.dp))
            Text(result, color = GoldLight, fontSize = 37.sp, fontWeight = FontWeight.Bold,
                maxLines = 1, softWrap = false, overflow = TextOverflow.Clip, textAlign = TextAlign.End)
        }
    }
}

@Composable
private fun KeyButton(label: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val utility = label in listOf("AC", "⌫", "%", "÷", "×", "−", "+", "+/−")
    val equals = label == "="
    Box(
        modifier.clip(RoundedCornerShape(17.dp))
            .background(if (equals) Gold else if (utility) Color(0xFF211D15) else Surface2)
            .border(1.dp, if (equals) Gold else if (utility) Color(0xFF383020) else Border, RoundedCornerShape(17.dp))
            .clickable { onClick() },
        contentAlignment = Alignment.Center
    ) {
        Text(label, color = if (equals) Color.Black else if (utility) GoldLight else Color.White,
            fontSize = if (label == "AC" || label == "⌫") 22.sp else 25.sp,
            fontWeight = if (equals) FontWeight.ExtraBold else FontWeight.SemiBold)
    }
}

@Composable
private fun ScientificScreen(
    expression: String, result: String, angleMode: String, onAngle: () -> Unit,
    onInput: (String) -> Unit, onClear: () -> Unit, onBackspace: () -> Unit,
    onCalculate: () -> Unit, onCopy: () -> Unit
) {
    Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.spacedBy(9.dp)) {
        DisplayCard(expression, result, "SCIENTIFIC", onCopy, Modifier.weight(0.28f))
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.End) {
            TextButton(onClick = onAngle) { Text(angleMode, color = Gold, fontWeight = FontWeight.Bold) }
        }
        val rows = listOf(
            listOf("sin(", "cos(", "tan(", "ln(", "log("),
            listOf("√(", "x²", "^", "π", "e"),
            listOf("(", ")", "!", "AC", "⌫"),
            listOf("7", "8", "9", "÷", "%"),
            listOf("4", "5", "6", "×", "−"),
            listOf("1", "2", "3", "+", "="),
            listOf("0", ".", "Ans", "DEG", "RAD")
        )
        Column(Modifier.weight(0.72f), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            rows.forEach { row ->
                Row(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    row.forEach { key ->
                        Box(
                            Modifier.weight(1f).fillMaxHeight().clip(RoundedCornerShape(11.dp))
                                .background(if (key in listOf("AC", "⌫", "=", "÷", "×", "−", "+")) Color(0xFF211D15) else Surface2)
                                .border(1.dp, Border, RoundedCornerShape(11.dp))
                                .clickable {
                                    when (key) {
                                        "AC" -> onClear()
                                        "⌫" -> onBackspace()
                                        "=" -> onCalculate()
                                        "x²" -> onInput("^2")
                                        "√(" -> onInput("sqrt(")
                                        "π" -> onInput("pi")
                                        "e" -> onInput("e")
                                        "!" -> onInput("!")
                                        "Ans" -> onInput(result)
                                        "DEG" -> if (angleMode != "DEG") onAngle()
                                        "RAD" -> if (angleMode != "RAD") onAngle()
                                        else -> onInput(key)
                                    }
                                },
                            contentAlignment = Alignment.Center
                        ) {
                            Text(key, color = GoldLight, fontSize = if (key.length > 3) 11.sp else 14.sp, fontWeight = FontWeight.SemiBold)
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun HistoryScreen(
    history: List<HistoryEntry>, onUse: (HistoryEntry) -> Unit, onCopy: (String) -> Unit,
    onDelete: (HistoryEntry) -> Unit, onClear: () -> Unit
) {
    Column(Modifier.fillMaxSize()) {
        Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("History", color = Color.White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
                Text("${history.size} saved calculations", color = Muted, fontSize = 12.sp)
            }
            if (history.isNotEmpty()) {
                TextButton(onClick = onClear) { Text("CLEAR ALL", color = Gold, fontSize = 11.sp) }
            }
        }
        if (history.isEmpty()) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("Your calculations will appear here.", color = Muted, fontSize = 13.sp)
            }
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(9.dp), contentPadding = PaddingValues(bottom = 12.dp)) {
                items(history, key = { it.timestamp }) { entry ->
                    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
                        .background(Surface).border(1.dp, Border, RoundedCornerShape(14.dp))
                        .clickable { onUse(entry) }.padding(14.dp)) {
                        Text(entry.expression, color = Muted, fontSize = 13.sp)
                        Spacer(Modifier.height(6.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(entry.result, color = GoldLight, fontSize = 21.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                            IconButton(onClick = { onCopy(entry.result) }) { Icon(Icons.Default.ContentCopy, null, tint = Gold, modifier = Modifier.size(18.dp)) }
                            IconButton(onClick = { onDelete(entry) }) { Icon(Icons.Default.Delete, null, tint = Muted, modifier = Modifier.size(18.dp)) }
                        }
                        Text(SimpleDateFormat("dd MMM yyyy, hh:mm a", Locale.getDefault()).format(Date(entry.timestamp)),
                            color = Muted, fontSize = 10.sp)
                    }
                }
            }
        }
    }
}

private data class UnitDef(val name: String, val factor: Double = 1.0, val offset: Double = 0.0)
private val unitGroups = linkedMapOf(
    "Length" to linkedMapOf(
        "Meter" to UnitDef("Meter", 1.0), "Kilometer" to UnitDef("Kilometer", 1000.0),
        "Centimeter" to UnitDef("Centimeter", .01), "Millimeter" to UnitDef("Millimeter", .001),
        "Mile" to UnitDef("Mile", 1609.344), "Yard" to UnitDef("Yard", .9144),
        "Foot" to UnitDef("Foot", .3048), "Inch" to UnitDef("Inch", .0254)
    ),
    "Weight" to linkedMapOf(
        "Kilogram" to UnitDef("Kilogram", 1.0), "Gram" to UnitDef("Gram", .001),
        "Milligram" to UnitDef("Milligram", .000001), "Pound" to UnitDef("Pound", .45359237),
        "Ounce" to UnitDef("Ounce", .028349523125), "Tonne" to UnitDef("Tonne", 1000.0)
    ),
    "Temperature" to linkedMapOf(
        "Celsius" to UnitDef("Celsius"), "Fahrenheit" to UnitDef("Fahrenheit"), "Kelvin" to UnitDef("Kelvin")
    ),
    "Area" to linkedMapOf(
        "Square meter" to UnitDef("Square meter", 1.0), "Square kilometer" to UnitDef("Square kilometer", 1e6),
        "Square foot" to UnitDef("Square foot", .09290304), "Acre" to UnitDef("Acre", 4046.8564224),
        "Hectare" to UnitDef("Hectare", 10000.0)
    ),
    "Volume" to linkedMapOf(
        "Liter" to UnitDef("Liter", 1.0), "Milliliter" to UnitDef("Milliliter", .001),
        "Cubic meter" to UnitDef("Cubic meter", 1000.0), "US gallon" to UnitDef("US gallon", 3.785411784),
        "Cup" to UnitDef("Cup", .2365882365)
    ),
    "Speed" to linkedMapOf(
        "Meter/second" to UnitDef("Meter/second", 1.0), "Kilometer/hour" to UnitDef("Kilometer/hour", 1.0 / 3.6),
        "Mile/hour" to UnitDef("Mile/hour", .44704), "Knot" to UnitDef("Knot", .514444)
    ),
    "Time" to linkedMapOf(
        "Second" to UnitDef("Second", 1.0), "Minute" to UnitDef("Minute", 60.0),
        "Hour" to UnitDef("Hour", 3600.0), "Day" to UnitDef("Day", 86400.0),
        "Week" to UnitDef("Week", 604800.0)
    ),
    "Data" to linkedMapOf(
        "Byte" to UnitDef("Byte", 1.0), "Kilobyte" to UnitDef("Kilobyte", 1000.0),
        "Megabyte" to UnitDef("Megabyte", 1e6), "Gigabyte" to UnitDef("Gigabyte", 1e9),
        "Kibibyte" to UnitDef("Kibibyte", 1024.0), "Mebibyte" to UnitDef("Mebibyte", 1048576.0)
    ),
    "Energy" to linkedMapOf(
        "Joule" to UnitDef("Joule", 1.0), "Kilojoule" to UnitDef("Kilojoule", 1000.0),
        "Calorie" to UnitDef("Calorie", 4.184), "Kilocalorie" to UnitDef("Kilocalorie", 4184.0),
        "Watt-hour" to UnitDef("Watt-hour", 3600.0), "Kilowatt-hour" to UnitDef("Kilowatt-hour", 3600000.0)
    )
)

@Composable
private fun ConverterScreen(onFeedback: () -> Unit, onCopy: (String) -> Unit) {
    var category by remember { mutableStateOf("Length") }
    var from by remember { mutableStateOf("Foot") }
    var to by remember { mutableStateOf("Kilometer") }
    var input by remember { mutableStateOf("1") }
    val units = unitGroups[category]?.keys?.toList() ?: emptyList()
    LaunchedEffect(category) {
        from = units.firstOrNull() ?: ""
        to = units.getOrNull(1) ?: units.firstOrNull() ?: ""
    }
    val converted = remember(category, from, to, input) {
        val number = input.toDoubleOrNull()
        if (number == null) "Invalid input" else try {
            formatNumber(convertUnits(number, category, from, to))
        } catch (_: Exception) { "Invalid conversion" }
    }
    Column(Modifier.fillMaxSize()) {
        Text("Unit Converter", color = Color.White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
        Text("Convert units instantly", color = Muted, fontSize = 13.sp, modifier = Modifier.padding(top = 3.dp, bottom = 12.dp))
        FieldLabel("CATEGORY")
        CompactDropdown(category, unitGroups.keys.toList()) { category = it; onFeedback() }
        Column(
            Modifier.fillMaxWidth().padding(top = 12.dp).clip(RoundedCornerShape(18.dp))
                .background(Surface).border(1.dp, Border, RoundedCornerShape(18.dp)).padding(14.dp)
        ) {
            FieldLabel("FROM")
            OutlinedTextField(
                value = input, onValueChange = { input = it.filter { c -> c.isDigit() || c in ".-" }.take(24) },
                modifier = Modifier.fillMaxWidth(), singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                colors = fieldColors(), shape = RoundedCornerShape(12.dp)
            )
            CompactDropdown(from, units) { from = it; onFeedback() }
            Box(Modifier.fillMaxWidth().padding(vertical = 8.dp), contentAlignment = Alignment.Center) {
                OutlinedButton(onClick = { val old = from; from = to; to = old; onFeedback() },
                    border = androidx.compose.foundation.BorderStroke(1.dp, Color(0xFF47391F)),
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = GoldLight),
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp)) {
                    Icon(Icons.Default.SwapVert, null, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(6.dp))
                    Text("SWAP UNITS", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                }
            }
            FieldLabel("TO")
            CompactDropdown(to, units) { to = it; onFeedback() }
            Column(
                Modifier.fillMaxWidth().padding(top = 12.dp).clip(RoundedCornerShape(14.dp))
                    .background(Color(0xFF211D15)).border(1.dp, Color(0xFF40331E), RoundedCornerShape(14.dp)).padding(14.dp)
            ) {
                Text("RESULT", color = Muted, fontSize = 10.sp, letterSpacing = 1.5.sp)
                Text(converted, color = GoldLight, fontSize = 29.sp, fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(top = 7.dp), maxLines = 2, overflow = TextOverflow.Ellipsis)
                TextButton(onClick = { onCopy(converted) }, contentPadding = PaddingValues(0.dp)) {
                    Text("COPY ↗", color = Gold, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}

@Composable
private fun FieldLabel(text: String) {
    Text(text, color = Gold, fontSize = 10.sp, fontWeight = FontWeight.Bold,
        letterSpacing = 1.5.sp, modifier = Modifier.padding(bottom = 6.dp))
}

@Composable
private fun CompactDropdown(value: String, options: List<String>, onSelected: (String) -> Unit) {
    var expanded by remember { mutableStateOf(false) }
    Box {
        Row(
            Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(11.dp))
                .background(Surface2).border(1.dp, Border, RoundedCornerShape(11.dp))
                .clickable { expanded = true }.padding(horizontal = 14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(value, color = Color.White, fontSize = 14.sp, modifier = Modifier.weight(1f))
            Text("⌄", color = Muted, fontSize = 20.sp)
        }
        DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false },
            modifier = Modifier.background(Color(0xFF202020)).heightIn(max = 320.dp)) {
            options.forEach { option ->
                DropdownMenuItem(text = { Text(option, color = if (option == value) GoldLight else Color.White) },
                    onClick = { onSelected(option); expanded = false })
            }
        }
    }
}

@Composable
private fun fieldColors() = OutlinedTextFieldDefaults.colors(
    focusedTextColor = Color.White, unfocusedTextColor = Color.White,
    focusedBorderColor = Gold, unfocusedBorderColor = Border,
    focusedContainerColor = Surface, unfocusedContainerColor = Surface,
    cursorColor = Gold
)

private fun convertUnits(value: Double, category: String, from: String, to: String): Double {
    if (category == "Temperature") {
        val celsius = when (from) {
            "Celsius" -> value
            "Fahrenheit" -> (value - 32.0) * 5.0 / 9.0
            "Kelvin" -> value - 273.15
            else -> value
        }
        return when (to) {
            "Celsius" -> celsius
            "Fahrenheit" -> celsius * 9.0 / 5.0 + 32.0
            "Kelvin" -> celsius + 273.15
            else -> celsius
        }
    }
    val group = unitGroups[category] ?: error("Unknown category")
    return value * (group[from]?.factor ?: error("Unknown unit")) / (group[to]?.factor ?: error("Unknown unit"))
}

@Composable
private fun Footer() {
    Row(Modifier.fillMaxWidth().height(20.dp), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
        Text("UNBOUND FORGE", color = Color(0xFF555555), fontSize = 8.sp, letterSpacing = 1.sp)
        Text("BUILT FOR PRECISION  ·  OFFLINE", color = Color(0xFF555555), fontSize = 8.sp, letterSpacing = .7.sp)
    }
}

private fun copyText(context: Context, value: String) {
    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    clipboard.setPrimaryClip(ClipData.newPlainText("Unbound Forge", value))
    Toast.makeText(context, "Copied", Toast.LENGTH_SHORT).show()
}

private fun loadHistory(raw: String): List<HistoryEntry> {
    return try {
        val array = JSONArray(raw)
        (0 until array.length()).map { i ->
            val item = array.getJSONObject(i)
            HistoryEntry(item.getString("expression"), item.getString("result"), item.getLong("timestamp"))
        }.sortedByDescending { it.timestamp }
    } catch (_: Exception) { emptyList() }
}

private fun formatNumber(value: Double): String {
    if (value == 0.0) return "0"
    if (abs(value) >= 1e12 || abs(value) < 1e-8) return String.format(Locale.US, "%.8g", value)
    return DecimalFormat("#,##0.##########").format(value)
}

private class ExpressionParser(private val source: String, private val degrees: Boolean) {
    private var pos = 0
    fun parse(): Double {
        val normalized = source.replace("×", "*").replace("÷", "/").replace("−", "-")
            .replace("π", "pi").replace("√", "sqrt")
        val parser = ExpressionParser(normalized, degrees)
        val value = parser.expression()
        parser.skipSpaces()
        if (parser.pos < parser.source.length) throw IllegalArgumentException("Unexpected character")
        return value
    }
    private fun skipSpaces() { while (pos < source.length && source[pos].isWhitespace()) pos++ }
    private fun eat(c: Char): Boolean {
        skipSpaces()
        if (pos < source.length && source[pos] == c) { pos++; return true }
        return false
    }
    private fun expression(): Double {
        var x = term()
        while (true) {
            x = when {
                eat('+') -> x + term()
                eat('-') -> x - term()
                else -> return x
            }
        }
    }
    private fun term(): Double {
        var x = power()
        while (true) {
            x = when {
                eat('*') -> x * power()
                eat('/') -> x / power()
                else -> return x
            }
        }
    }
    private fun power(): Double {
        var x = unary()
        if (eat('^')) x = x.pow(power())
        return x
    }
    private fun unary(): Double {
        if (eat('+')) return unary()
        if (eat('-')) return -unary()
        var x = primary()
        while (true) {
            when {
                eat('!') -> {
                    if (x < 0 || x > 170 || x % 1.0 != 0.0) throw IllegalArgumentException("Factorial requires an integer from 0 to 170")
                    var f = 1.0
                    for (i in 2..x.toInt()) f *= i
                    x = f
                }
                eat('%') -> x /= 100.0
                else -> return x
            }
        }
        return x
    }
    private fun primary(): Double {
        skipSpaces()
        if (eat('(')) {
            val x = expression()
            if (!eat(')')) throw IllegalArgumentException("Missing closing bracket")
            return x
        }
        if (pos < source.length && (source[pos].isDigit() || source[pos] == '.')) return number()
        val name = identifier()
        if (name.isNotEmpty()) {
            if (name == "pi") return Math.PI
            if (name == "e") return Math.E
            if (!eat('(')) throw IllegalArgumentException("Expected ( after $name")
            val arg = expression()
            if (!eat(')')) throw IllegalArgumentException("Missing closing bracket")
            val angle = if (degrees) Math.toRadians(arg) else arg
            return when (name.lowercase()) {
                "sin" -> sin(angle)
                "cos" -> cos(angle)
                "tan" -> tan(angle)
                "asin" -> asin(arg).let { if (degrees) Math.toDegrees(it) else it }
                "acos" -> acos(arg).let { if (degrees) Math.toDegrees(it) else it }
                "atan" -> atan(arg).let { if (degrees) Math.toDegrees(it) else it }
                "sqrt" -> sqrt(arg)
                "ln" -> ln(arg)
                "log" -> log10(arg)
                "abs" -> abs(arg)
                else -> throw IllegalArgumentException("Unknown function: $name")
            }
        }
        throw IllegalArgumentException("Enter a number")
    }
    private fun number(): Double {
        skipSpaces()
        val start = pos
        while (pos < source.length && (source[pos].isDigit() || source[pos] == '.')) pos++
        if (pos < source.length && source[pos] in "eE") {
            pos++
            if (pos < source.length && source[pos] in "+-") pos++
            while (pos < source.length && source[pos].isDigit()) pos++
        }
        return source.substring(start, pos).toDoubleOrNull() ?: throw IllegalArgumentException("Invalid number")
    }
    private fun identifier(): String {
        skipSpaces()
        val start = pos
        while (pos < source.length && source[pos].isLetter()) pos++
        return source.substring(start, pos)
    }
}
