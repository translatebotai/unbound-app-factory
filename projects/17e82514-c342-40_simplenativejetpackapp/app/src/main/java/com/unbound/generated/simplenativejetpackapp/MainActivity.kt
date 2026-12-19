package com.unbound.generated.simplenativejetpackapp

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.unbound.generated.simplenativejetpackapp.ui.theme.SimpleNativeJetpackAppTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            SimpleNativeJetpackAppTheme {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    TasbeehApp()
                }
            }
        }
    }
}

fun vibrateDevice(context: Context, long: Boolean = false) {
    try {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = if (long) {
                VibrationEffect.createOneShot(100, VibrationEffect.DEFAULT_AMPLITUDE)
            } else {
                VibrationEffect.createOneShot(30, VibrationEffect.DEFAULT_AMPLITUDE)
            }
            vibrator.vibrate(effect)
        } else {
            @Suppress("DEPRECATION")
            if (long) vibrator.vibrate(100) else vibrator.vibrate(30)
        }
    } catch (_: Exception) {
    }
}

@OptIn(ExperimentalFoundationApi::class, ExperimentalMaterial3Api::class)
@Composable
fun TasbeehApp() {
    val context = LocalContext.current
    var count by remember { mutableStateOf(0) }
    var target by remember { mutableStateOf(33) }
    var totalCount by remember { mutableStateOf(0) }
    var selectedPhraseIndex by remember { mutableStateOf(0) }
    var isSoundEnabled by remember { mutableStateOf(true) }

    val phrases = listOf(
        "Subhanallah" to "Glory be to Allah",
        "Alhamdulillah" to "Praise be to Allah",
        "Allahu Akbar" to "Allah is the Greatest",
        "Astaghfirullah" to "I seek forgiveness from Allah",
        "La ilaha illallah" to "There is no deity except Allah",
        "Free Counter" to "Custom count mode"
    )

    val customTargets = listOf(33, 99, 100, 500, 1000)

    Scaffold(
        topBar = {
            TopAppBar(
                title = { 
                    Column {
                        Text("Tasbeeh & Counter", fontWeight = FontWeight.Bold, fontSize = 20.sp)
                        Text("Digital Dhikr Companion", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                },
                actions = {
                    IconButton(onClick = {
                        count = 0
                        vibrateDevice(context, true)
                    }) {
                        Icon(Icons.Default.Refresh, contentDescription = "Reset Count")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
                )
            )
        }
    ) { paddingValues ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .background(
                    Brush.verticalGradient(
                        listOf(
                            MaterialTheme.colorScheme.surface,
                            MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.15f)
                        )
                    )
                )
                .padding(16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            // Phrase Selector Chips
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                ScrollableTabRow(
                    selectedTabIndex = selectedPhraseIndex,
                    edgePadding = 8.dp,
                    containerColor = Color.Transparent,
                    divider = {}
                ) {
                    phrases.forEachIndexed { index, (title, _) ->
                        Tab(
                            selected = selectedPhraseIndex == index,
                            onClick = { 
                                selectedPhraseIndex = index
                                count = 0
                                vibrateDevice(context)
                            },
                            text = { Text(title, fontWeight = FontWeight.SemiBold) }
                        )
                    }
                }

                Spacer(modifier = Modifier.height(8.dp))
                
                Card(
                    shape = RoundedCornerShape(12.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.4f)),
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 8.dp)
                ) {
                    Column(
                        modifier = Modifier.padding(12.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            text = phrases[selectedPhraseIndex].second,
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSecondaryContainer,
                            fontWeight = FontWeight.Medium
                        )
                    }
                }
            }

            // Main Counter Display & Big Button
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .size(280.dp)
                    .shadow(elevation = 12.dp, shape = CircleShape)
                    .clip(CircleShape)
                    .background(
                        Brush.radialGradient(
                            listOf(
                                MaterialTheme.colorScheme.primary,
                                MaterialTheme.colorScheme.primaryContainer
                            )
                        )
                    )
                    .combinedClickable(
                        onClick = {
                            count++
                            totalCount++
                            if (isSoundEnabled) {
                                vibrateDevice(context)
                            }
                            if (target > 0 && count >= target) {
                                vibrateDevice(context, true)
                            }
                        },
                        onLongClick = {
                            count = 0
                            vibrateDevice(context, true)
                        }
                    )
            ) {
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center
                ) {
                    Text(
                        text = "$count",
                        fontSize = 72.sp,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.onPrimary
                    )
                    if (target > 0) {
                        Text(
                            text = "Target: $target",
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Medium,
                            color = MaterialTheme.colorScheme.onPrimary.copy(alpha = 0.8f)
                        )
                    } else {
                        Text(
                            text = "Free Mode",
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Medium,
                            color = MaterialTheme.colorScheme.onPrimary.copy(alpha = 0.8f)
                        )
                    }
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = "Tap anywhere to count",
                        fontSize = 12.sp,
                        color = MaterialTheme.colorScheme.onPrimary.copy(alpha = 0.6f)
                    )
                }
            }

            // Controls & Targets
            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    text = "Total Sessions Count: $totalCount",
                    style = MaterialTheme.typography.bodyLarge,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.primary
                )

                Spacer(modifier = Modifier.height(12.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    customTargets.forEach { t ->
                        FilterChip(
                            selected = target == t,
                            onClick = { 
                                target = t 
                                count = 0
                                vibrateDevice(context)
                            },
                            label = { Text("$t") }
                        )
                    }
                    FilterChip(
                        selected = target == 0,
                        onClick = { 
                            target = 0
                            count = 0
                            vibrateDevice(context)
                        },
                        label = { Text("None") }
                    )
                }

                Spacer(modifier = Modifier.height(8.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Switch(
                            checked = isSoundEnabled,
                            onCheckedChange = { isSoundEnabled = it }
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Vibration Feedback", style = MaterialTheme.typography.bodyMedium)
                    }

                    OutlinedButton(
                        onClick = {
                            count = 0
                            totalCount = 0
                            vibrateDevice(context, true)
                        },
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Text("Reset All")
                    }
                }
            }
        }
    }
}
