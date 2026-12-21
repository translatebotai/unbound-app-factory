package com.goldledger.app.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

object GoldColors {
    val AmoledBlack = Color(0xFF000000)
    val Obsidian = Color(0xFF0B0A07)
    val CharcoalCard = Color(0xFF13110C)
    val ElevatedCard = Color(0xFF1A1710)
    val BorderSubtle = Color(0xFF2B2415)
    val BorderGold = Color(0x66D4AF37)

    val GoldBright = Color(0xFFF6D975)
    val GoldPrimary = Color(0xFFD4AF37)
    val GoldDeep = Color(0xFF9C761B)
    val GoldMuted = Color(0xFF8C7A4A)

    val TextPrimary = Color(0xFFF7F3E8)
    val TextSecondary = Color(0xFFACA38B)
    val TextTertiary = Color(0xFF6F6857)

    val IncomeEmerald = Color(0xFF4CD99A)
    val ExpenseRose = Color(0xFFE56B6F)
    val UdhaarAmber = Color(0xFFF4B942)
    val DeleteCrimson = Color(0xFFB3261E)

    val MetallicGoldBrush = Brush.linearGradient(
        colors = listOf(GoldBright, GoldPrimary, GoldDeep)
    )

    val LuxuryCardBrush = Brush.linearGradient(
        colors = listOf(Color(0xFF1F190D), Color(0xFF110F0A), Color(0xFF0B0906))
    )

    val GoldBorderBrush = Brush.linearGradient(
        colors = listOf(
            Color(0xAAF8DF85),
            Color(0x55D4AF37),
            Color(0x289C761B)
        )
    )
}

private val GoldDarkScheme = darkColorScheme(
    primary = GoldColors.GoldPrimary,
    onPrimary = GoldColors.AmoledBlack,
    primaryContainer = Color(0xFF2C230D),
    onPrimaryContainer = GoldColors.GoldBright,
    secondary = GoldColors.GoldBright,
    onSecondary = GoldColors.AmoledBlack,
    background = GoldColors.AmoledBlack,
    onBackground = GoldColors.TextPrimary,
    surface = GoldColors.Obsidian,
    onSurface = GoldColors.TextPrimary,
    surfaceVariant = GoldColors.CharcoalCard,
    onSurfaceVariant = GoldColors.TextSecondary,
    outline = GoldColors.BorderSubtle,
    error = GoldColors.ExpenseRose,
    onError = GoldColors.AmoledBlack
)

@Composable
fun GoldLedgerTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = GoldDarkScheme,
        content = content
    )
}