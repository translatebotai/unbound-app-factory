package com.unboundforge.goldledger.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp

object GoldColors {
    val AmoledBlack = Color(0xFF000000)
    val ObsidianSurface = Color(0xFF0A0A0A)
    val ObsidianCard = Color(0xFF12110E)
    val ObsidianElevated = Color(0xFF1B1914)

    val GoldLight = Color(0xFFFBE798)
    val GoldPrimary = Color(0xFFD4AF37)
    val GoldDeep = Color(0xFFA67C1E)
    val GoldMuted = Color(0xFF6E5823)
    val GoldSubtle = Color(0x26D4AF37)
    val GoldGlow = Color(0x38D4AF37)

    val EmeraldIncome = Color(0xFF4ADE80)
    val EmeraldBg = Color(0x1F4ADE80)
    val CrimsonExpense = Color(0xFFF87171)
    val CrimsonBg = Color(0x1FF87171)
    val CrimsonDeep = Color(0xFF5C1515)
    val AmberUdhaar = Color(0xFFFBBF24)
    val AmberBg = Color(0x1FFBBF24)

    val TextPrimary = Color(0xFFF7F4EB)
    val TextSecondary = Color(0xFFA8A293)
    val TextMuted = Color(0xFF6E6A60)
    val BorderHairline = Color(0xFF2B2518)
    val BorderGoldSoft = Color(0x55D4AF37)

    val MetallicGoldBrush = Brush.linearGradient(
        colors = listOf(GoldLight, GoldPrimary, GoldDeep)
    )

    val MetallicGoldBorderBrush = Brush.linearGradient(
        colors = listOf(
            GoldLight.copy(alpha = 0.85f),
            GoldPrimary.copy(alpha = 0.55f),
            GoldDeep.copy(alpha = 0.35f),
            GoldPrimary.copy(alpha = 0.70f)
        )
    )

    val LuxuryCardBrush = Brush.linearGradient(
        colors = listOf(
            Color(0xFF1B1710),
            Color(0xFF100F0C),
            Color(0xFF0A0A09)
        )
    )
}

private val GoldLedgerColorScheme = darkColorScheme(
    primary = GoldColors.GoldPrimary,
    onPrimary = GoldColors.AmoledBlack,
    primaryContainer = GoldColors.GoldMuted,
    onPrimaryContainer = GoldColors.GoldLight,
    secondary = GoldColors.GoldLight,
    onSecondary = GoldColors.AmoledBlack,
    background = GoldColors.AmoledBlack,
    onBackground = GoldColors.TextPrimary,
    surface = GoldColors.ObsidianSurface,
    onSurface = GoldColors.TextPrimary,
    surfaceVariant = GoldColors.ObsidianCard,
    onSurfaceVariant = GoldColors.TextSecondary,
    outline = GoldColors.BorderHairline,
    error = GoldColors.CrimsonExpense,
    onError = GoldColors.AmoledBlack
)

private val GoldLedgerTypography = Typography(
    displaySmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Bold,
        fontSize = 34.sp,
        lineHeight = 40.sp,
        letterSpacing = (-0.6).sp
    ),
    headlineSmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 22.sp,
        lineHeight = 28.sp,
        letterSpacing = (-0.2).sp
    ),
    titleMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 16.sp,
        lineHeight = 22.sp
    ),
    bodyMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 14.sp,
        lineHeight = 20.sp
    ),
    labelMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 12.sp,
        lineHeight = 16.sp,
        letterSpacing = 0.4.sp
    ),
    labelSmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 11.sp,
        lineHeight = 14.sp,
        letterSpacing = 0.6.sp
    )
)

@Composable
fun GoldLedgerTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = GoldLedgerColorScheme,
        typography = GoldLedgerTypography,
        content = content
    )
}