package com.unbound.generated.simplenativejetpackapp.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat

val PureBlack = Color(0xFF000000)
val MetallicGold = Color(0xFFFFD700)
val GoldDark = Color(0xFF1C190D)
val GoldDim = Color(0xFFCCA732)
val ResetRedBg = Color(0xFF330000)
val ResetRedFg = Color(0xFFFF6666)

private val NoorTasbeehColorScheme = darkColorScheme(
    primary = MetallicGold,
    onPrimary = PureBlack,
    primaryContainer = GoldDark,
    onPrimaryContainer = MetallicGold,
    secondary = GoldDim,
    onSecondary = PureBlack,
    background = PureBlack,
    onBackground = MetallicGold,
    surface = PureBlack,
    onSurface = MetallicGold,
    surfaceVariant = GoldDark,
    onSurfaceVariant = MetallicGold
)

@Composable
fun SimpleNativeJetpackAppTheme(
    darkTheme: Boolean = true,
    dynamicColor: Boolean = false,
    content: @Composable () -> Unit
) {
    val colorScheme = NoorTasbeehColorScheme
    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as Activity).window
            window.statusBarColor = PureBlack.toArgb()
            window.navigationBarColor = PureBlack.toArgb()
            WindowCompat.getInsetsController(window, view).apply {
                isAppearanceLightStatusBars = false
                isAppearanceLightNavigationBars = false
            }
        }
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography,
        content = content
    )
}
