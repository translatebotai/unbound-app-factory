package com.unbound.generated.simplenativejetpackapp

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.unbound.generated.simplenativejetpackapp.ui.theme.*
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            SimpleNativeJetpackAppTheme {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    NoorTasbeehApp()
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
                VibrationEffect.createOneShot(80, VibrationEffect.DEFAULT_AMPLITUDE)
            } else {
                VibrationEffect.createOneShot(25, VibrationEffect.DEFAULT_AMPLITUDE)
            }
            vibrator.vibrate(effect)
        } else {
            @Suppress("DEPRECATION")
            if (long) vibrator.vibrate(80) else vibrator.vibrate(25)
        }
    } catch (_: Exception) {
    }
}

@Composable
fun NoorTasbeehApp() {
    val context = LocalContext.current
    var count by remember { mutableStateOf(0) }
    var rounds by remember { mutableStateOf(0) }
    var target by remember { mutableStateOf(33) }
    var selectedPhraseIndex by remember { mutableStateOf(0) }

    val phrases = listOf(
        "SubhanAllah",
        "Alhamdulillah",
        "Allahu Akbar",
        "Astaghfirullah",
        "Free Count"
    )

    var isPressed by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(
        targetValue = if (isPressed) 0.93f else 1f,
        animationSpec = spring(dampingRatio = 0.4f, stiffness = 400f),
        label = "bounce"
    )

    val scope = rememberCoroutineScope()

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(PureBlack)
            .windowInsetsPadding(WindowInsets.systemBars)
            .padding(20.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.SpaceBetween,
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            // Header / Title & Phrase Chips
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = "✨ NOOR TASBEEH ✨",
                    color = MetallicGold,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold,
                    letterSpacing = 2.sp,
                    textAlign = TextAlign.Center
                )
                
                Spacer(modifier = Modifier.height(14.dp))

                // Scrollable or Flow Chips
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.Center
                ) {
                    // We can display pills cleanly
                    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            phrases.take(3).forEachIndexed { index, phrase ->
                                val isSelected = selectedPhraseIndex == index
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(34.dp)
                                        .clip(RoundedCornerShape(17.dp))
                                        .background(if (isSelected) MetallicGold else GoldDark)
                                        .border(1.dp, MetallicGold, RoundedCornerShape(17.dp))
                                        .clickable {
                                            selectedPhraseIndex = index
                                            vibrateDevice(context, false)
                                        },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = phrase,
                                        color = if (isSelected) PureBlack else MetallicGold,
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        maxLines = 1
                                    )
                                }
                            }
                        }
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                            modifier = Modifier.padding(horizontal = 24.dp)
                        ) {
                            phrases.drop(3).forEachIndexed { idx, phrase ->
                                val realIndex = idx + 3
                                val isSelected = selectedPhraseIndex == realIndex
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(34.dp)
                                        .clip(RoundedCornerShape(17.dp))
                                        .background(if (isSelected) MetallicGold else GoldDark)
                                        .border(1.dp, MetallicGold, RoundedCornerShape(17.dp))
                                        .clickable {
                                            selectedPhraseIndex = realIndex
                                            vibrateDevice(context, false)
                                        },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = phrase,
                                        color = if (isSelected) PureBlack else MetallicGold,
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        maxLines = 1
                                    )
                                }
                            }
                        }
                    }
                }
            }

            // Center Area: Glowing Circle Ring Button with Count
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.Center
            ) {
                Text(
                    text = phrases[selectedPhraseIndex].uppercase(),
                    color = GoldDim,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                    letterSpacing = 1.5.sp,
                    textAlign = TextAlign.Center
                )

                Spacer(modifier = Modifier.height(20.dp))

                Box(
                    modifier = Modifier
                        .size(230.dp)
                        .scale(scale)
                        .shadow(25.dp, CircleShape, spotColor = MetallicGold, ambientColor = MetallicGold)
                        .clip(CircleShape)
                        .background(
                            Brush.radialGradient(
                                colors = listOf(Color(0xFF2A240E), PureBlack)
                            )
                        )
                        .border(3.dp, MetallicGold, CircleShape)
                        .clickable {
                            vibrateDevice(context, false)
                            count++
                            if (count >= target) {
                                rounds++
                                count = 0
                                vibrateDevice(context, true)
                            }
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            text = count.toString(),
                            color = MetallicGold,
                            fontSize = 68.sp,
                            fontWeight = FontWeight.Bold,
                            lineHeight = 68.sp
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = "TAP TO COUNT",
                            color = MetallicGold.copy(alpha = 0.7f),
                            fontSize = 10.sp,
                            fontWeight = FontWeight.Bold,
                            letterSpacing = 2.sp
                        )
                    }
                }

                Spacer(modifier = Modifier.height(20.dp))

                // Stats Box
                Row(
                    modifier = Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(Color(0xFF0F0F0F))
                        .border(1.dp, MetallicGold.copy(alpha = 0.4f), RoundedCornerShape(12.dp))
                        .padding(horizontal = 30.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(40.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("ROUNDS", color = GoldDim, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                        Spacer(modifier = Modifier.height(2.dp))
                        Text(rounds.toString(), color = MetallicGold, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                    }
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("TARGET", color = GoldDim, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                        Spacer(modifier = Modifier.height(2.dp))
                        Text(target.toString(), color = MetallicGold, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }

            // Bottom Actions: Goal Button & Reset Button
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Goal button
                var showGoalDialog by remember { mutableStateOf(false) }
                Box(
                    modifier = Modifier
                        .height(44.dp)
                        .clip(RoundedCornerShape(10.dp))
                        .background(PureBlack)
                        .border(1.dp, MetallicGold, RoundedCornerShape(10.dp))
                        .clickable { showGoalDialog = true }
                        .padding(horizontal = 20.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "Goal: $target",
                        color = MetallicGold,
                        fontWeight = FontWeight.Bold,
                        fontSize = 13.sp
                    )
                }

                if (showGoalDialog) {
                    AlertDialog(
                        onDismissRequest = { showGoalDialog = false },
                        containerColor = Color(0xFF111111),
                        title = { Text("Select Target Goal", color = MetallicGold, fontSize = 18.sp) },
                        text = {
                            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                listOf(33, 99, 100, 500, 1000).forEach { goalOpt ->
                                    Button(
                                        onClick = {
                                            target = goalOpt
                                            count = 0
                                            showGoalDialog = false
                                            vibrateDevice(context, false)
                                        },
                                        colors = ButtonDefaults.buttonColors(
                                            containerColor = if (target == goalOpt) MetallicGold else GoldDark,
                                            contentColor = if (target == goalOpt) PureBlack else MetallicGold
                                        ),
                                        modifier = Modifier.fillMaxWidth()
                                    ) {
                                        Text("Target: $goalOpt", fontWeight = FontWeight.Bold)
                                    }
                                }
                            }
                        },
                        confirmButton = {
                            TextButton(onClick = { showGoalDialog = false }) {
                                Text("Close", color = MetallicGold)
                            }
                        }
                    )
                }

                // Reset button
                Box(
                    modifier = Modifier
                        .height(44.dp)
                        .clip(RoundedCornerShape(10.dp))
                        .background(ResetRedBg)
                        .border(1.dp, ResetRedFg, RoundedCornerShape(10.dp))
                        .clickable {
                            count = 0
                            rounds = 0
                            vibrateDevice(context, true)
                        }
                        .padding(horizontal = 24.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "RESET",
                        color = ResetRedFg,
                        fontWeight = FontWeight.Bold,
                        fontSize = 13.sp,
                        letterSpacing = 1.5.sp
                    )
                }
            }
        }
    }
}
