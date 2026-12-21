package com.goldledger.app

import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.goldledger.app.data.LedgerStorage
import com.goldledger.app.ui.GoldLedgerScreen
import com.goldledger.app.ui.theme.GoldLedgerTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.BLACK),
            navigationBarStyle = SystemBarStyle.dark(Color.BLACK)
        )
        val storage = LedgerStorage(applicationContext)
        setContent {
            GoldLedgerTheme {
                GoldLedgerScreen(storage = storage)
            }
        }
    }
}