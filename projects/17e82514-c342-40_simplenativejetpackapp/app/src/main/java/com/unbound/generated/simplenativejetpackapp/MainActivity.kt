package com.unbound.generated.simplenativejetpackapp

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            TasbeehAppTheme {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = Color.Black
                ) {
                    TasbeehScreen()
                }
            }
        }
    }
}

@Composable
fun TasbeehAppTheme(content: @Composable () -> Unit) {
    val darkColorScheme = darkColorScheme(
        primary = Color(0xFFFFD700),
        secondary = Color(0xFFDAA520),
        background = Color.Black,
        surface = Color(0xFF0F0F0F),
        onPrimary = Color.Black,
        onBackground = Color(0xFFFFD700),
        onSurface = Color(0xFFFFD700)
    )
    MaterialTheme(
        colorScheme = darkColorScheme,
        content = content
    )
}

@Composable
fun TasbeehScreen() {
    val context = LocalContext.current
    var count by remember { mutableStateOf(0) }
    var target by remember { mutableStateOf(33) }
    var totalRounds by remember { mutableStateOf(0) }
    var selectedPhrase by remember { mutableStateOf("SubhanAllah") }
    var showTargetDialog by remember { mutableStateOf(false) }

    val phrases = listOf("SubhanAllah", "Alhamdulillah", "Allahu Akbar", "Astaghfirullah", "Free Count")
    val targetOptions = listOf(33, 99, 100, 500, 1000)

    var isPressed by remember { mutableStateOf(false) }
    val scaleAnim by animateFloatAsState(
        targetValue = if (isPressed) 0.94f else 1.0f,
        animationSpec = spring(dampingRatio = 0.4f, stiffness = 400f),
        label = "buttonScale"
    )

    fun triggerVibration() {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vibratorManager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vibratorManager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(35, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(35)
            }
        } catch (e: Exception) {
            // Ignore if vibration fails or permission denied
        }
    }

    val goldPrimary = Color(0xFFFFD700)
    val goldDark = Color(0xFF1C190D)
    val goldBorder = Color(0xFFD4AF37)

    // Main scrollable layout to prevent any overflow or clipping at the top/bottom on different screen sizes
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .windowInsetsPadding(WindowInsets.statusBars)
            .windowInsetsPadding(WindowInsets.navigationBars)
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        // Top Header
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Spacer(modifier = Modifier.height(8.dp))
            Text(
                text = "✨ NOOR TASBEEH ✨",
                color = goldPrimary,
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                letterSpacing = 2.sp
            )
            Spacer(modifier = Modifier.height(12.dp))

            // Phrase Chips Row
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.Center
            ) {
                ScrollableTabRow(
                    selectedTabIndex = phrases.indexOf(selectedPhrase).coerceAtLeast(0),
                    containerColor = Color.Transparent,
                    contentColor = goldPrimary,
                    edgePadding = 8.dp,
                    indicator = {},
                    divider = {}
                ) {
                    phrases.forEach { phrase ->
                        val isSelected = selectedPhrase == phrase
                        Surface(
                            modifier = Modifier
                                .padding(horizontal = 4.dp)
                                .clip(RoundedCornerShape(16.dp))
                                .clickable { selectedPhrase = phrase },
                            color = if (isSelected) goldPrimary else goldDark,
                            border = androidx.compose.foundation.BorderStroke(1.dp, goldBorder)
                        ) {
                            Text(
                                text = phrase,
                                color = if (isSelected) Color.Black else goldPrimary,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp)
                            )
                        }
                    }
                }
            }
        }

        Spacer(modifier = Modifier.height(24.dp))

        // Center Big Tasbeeh Button & Counter Display
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Text(
                text = selectedPhrase.uppercase(),
                color = Color(0xFFCCA732),
                fontSize = 13.sp,
                fontWeight = FontWeight.Bold,
                letterSpacing = 1.5.sp,
                textAlign = TextAlign.Center
            )
            
            Spacer(modifier = Modifier.height(24.dp))

            // Interactive Circular Tasbeeh Tap Button
            Box(
                modifier = Modifier
                    .size(230.dp)
                    .scale(scaleAnim)
                    .clip(CircleShape)
                    .background(
                        brush = androidx.compose.ui.graphics.Brush.radialGradient(
                            colors = listOf(Color(0xFF2A240E), Color.Black)
                        )
                    )
                    .border(3.dp, goldPrimary, CircleShape)
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null
                    ) {
                        triggerVibration()
                        isPressed = true
                        count++
                        if (count >= target) {
                            totalRounds++
                            count = 0
                        }
                    },
                contentAlignment = Alignment.Center
            ) {
                // Quick reset press animation handler
                LaunchedEffect(isPressed) {
                    if (isPressed) {
                        kotlinx.coroutines.delay(100)
                        isPressed = false
                    }
                }

                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = count.toString(),
                        color = goldPrimary,
                        fontSize = 68.sp,
                        fontWeight = FontWeight.Bold,
                        textAlign = TextAlign.Center,
                        lineHeight = 70.sp
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = "TAP TO COUNT",
                        color = goldBorder.copy(alpha = 0.8f),
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        letterSpacing = 2.sp
                    )
                }
            }

            Spacer(modifier = Modifier.height(24.dp))

            // Stats Card
            Row(
                modifier = Modifier
                    .clip(RoundedCornerShape(14.dp))
                    .background(Color(0xFF0F0F0F))
                    .border(1.dp, goldBorder.copy(alpha = 0.4f), RoundedCornerShape(14.dp))
                    .padding(horizontal = 24.dp, vertical = 12.dp),
                horizontalArrangement = Arrangement.spacedBy(36.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(text = "ROUNDS", color = goldBorder, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                    Spacer(modifier = Modifier.height(2.dp))
                    Text(text = totalRounds.toString(), color = goldPrimary, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                }
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(text = "TARGET", color = goldBorder, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                    Spacer(modifier = Modifier.height(2.dp))
                    Text(text = target.toString(), color = goldPrimary, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                }
            }
        }

        Spacer(modifier = Modifier.height(24.dp))

        // Bottom Action Controls
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(bottom = 12.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Target Goal Button
            OutlinedButton(
                onClick = { showTargetDialog = true },
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.outlinedButtonColors(contentColor = goldPrimary),
                border = androidx.compose.foundation.BorderStroke(1.dp, goldPrimary),
                modifier = Modifier.height(48.dp)
            ) {
                Text(text = "Goal: $target", fontWeight = FontWeight.Bold, fontSize = 13.sp)
            }

            // Reset Button
            Button(
                onClick = {
                    count = 0
                    totalRounds = 0
                    triggerVibration()
                },
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF330000)),
                border = androidx.compose.foundation.BorderStroke(1.dp, Color(0xFFFF4444)),
                modifier = Modifier.height(48.dp)
            ) {
                Text(
                    text = "RESET",
                    color = Color(0xFFFF6666),
                    fontWeight = FontWeight.Bold,
                    fontSize = 13.sp,
                    letterSpacing = 1.5.sp
                )
            }
        }
    }

    // Target Selection Dialog
    if (showTargetDialog) {
        AlertDialog(
            onDismissRequest = { showTargetDialog = false },
            containerColor = Color(0xFF141414),
            title = {
                Text(
                    text = "Select Dhikr Target",
                    color = goldPrimary,
                    fontWeight = FontWeight.Bold,
                    fontSize = 18.sp
                )
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    targetOptions.forEach { t ->
                        Button(
                            onClick = {
                                target = t
                                count = 0
                                showTargetDialog = false
                            },
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(10.dp),
                            colors = ButtonDefaults.buttonColors(
                                containerColor = if (target == t) goldPrimary else goldDark
                            ),
                            border = androidx.compose.foundation.BorderStroke(1.dp, goldBorder)
                        ) {
                            Text(
                                text = "$t Counts",
                                color = if (target == t) Color.Black else goldPrimary,
                                fontWeight = FontWeight.Bold
                            )
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showTargetDialog = false }) {
                    Text("Cancel", color = goldPrimary)
                }
            }
        )
    }
}
