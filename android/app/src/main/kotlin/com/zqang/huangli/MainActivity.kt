package com.zqang.huangli

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.clearAndSetSemantics
import com.zqang.huangli.design.LocalShowSettings
import com.zqang.huangli.screens.SettingsScreen
import android.graphics.Color as AndroidColor
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.LifecycleResumeEffect
import com.zqang.huangli.design.LocalPalette
import com.zqang.huangli.design.Sound
import com.zqang.huangli.design.silk
import com.zqang.huangli.design.systemPalette
import com.zqang.huangli.model.Day
import com.zqang.huangli.model.Store
import com.zqang.huangli.screens.FortuneScreen
import com.zqang.huangli.screens.MonthScreen
import com.zqang.huangli.screens.MoreScreen
import com.zqang.huangli.screens.Screen
import com.zqang.huangli.screens.SlipBar
import com.zqang.huangli.screens.TodayScreen
import com.zqang.huangli.screens.Tool
import kotlinx.coroutines.delay
import java.time.Duration
import java.time.LocalDateTime

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // The cloth is always dark, so the clock is always white.
        enableEdgeToEdge(SystemBarStyle.dark(AndroidColor.TRANSPARENT), SystemBarStyle.dark(AndroidColor.TRANSPARENT))
        super.onCreate(savedInstanceState)
        Sound.load(applicationContext)
        setContent { CompositionLocalProvider(LocalPalette provides systemPalette()) { Root() } }
    }
}

@Composable
private fun Root() {
    val context = LocalContext.current
    val store = remember { Store(context.applicationContext) }
    var screen by rememberSaveable { mutableStateOf(Screen.Today) }
    var dayNumber by rememberSaveable { mutableStateOf(Day.today.jdn) }
    var todayNumber by rememberSaveable { mutableStateOf(Day.today.jdn) }
    var showsChart by rememberSaveable { mutableStateOf(false) }
    var tool by rememberSaveable { mutableStateOf<Tool?>(null) }
    var showsSettings by rememberSaveable { mutableStateOf(false) }
    val today = Day(todayNumber)

    /** Follows midnight, but leaves the page alone when the user is looking at another date. */
    fun refreshToday() {
        val now = Day.today.jdn
        if (now == todayNumber) return
        if (dayNumber == todayNumber) dayNumber = now
        todayNumber = now
    }
    LifecycleResumeEffect(Unit) { refreshToday(); onPauseOrDispose {} }
    LaunchedEffect(todayNumber) {
        while (true) {
            val now = LocalDateTime.now()
            delay(Duration.between(now, now.toLocalDate().plusDays(1).atStartOfDay()).toMillis() + 500)
            refreshToday()
        }
    }

    val open = { day: Day -> dayNumber = day.jdn; screen = Screen.Today }
    val isDeep = (screen == Screen.Fortune && showsChart) || (screen == Screen.More && tool != null)
    BackHandler(screen != Screen.Today || isDeep) {
        if (isDeep) { if (screen == Screen.Fortune) showsChart = false else tool = null } else screen = Screen.Today
    }

    val kept = rememberSaveableStateHolder()
    CompositionLocalProvider(LocalShowSettings provides { showsSettings = true }) { Column(Modifier.fillMaxSize().silk().then(if (showsSettings) Modifier.clearAndSetSemantics {} else Modifier)) {
        Box(Modifier.weight(1f)) {
            kept.SaveableStateProvider(screen) {
                when (screen) {
                    Screen.Today -> TodayScreen(Day(dayNumber), today, store) { dayNumber = it.jdn }
                    Screen.Month -> MonthScreen(Day(dayNumber), today, store, open)
                    Screen.Fortune -> FortuneScreen(today, store, showsChart) { showsChart = it }
                    Screen.More -> MoreScreen(today, store, tool, { tool = it }, open)
                }
            }
        }
        SlipBar(screen) { if (it == screen) { showsChart = false; tool = null } else screen = it }
    } }
    AnimatedVisibility(showsSettings, enter = slideInVertically(tween(360)) { it }, exit = slideOutVertically(tween(300)) { it }) {
        BackHandler { showsSettings = false }
        // The empty pointer input keeps taps away from the screen below.
        Box(Modifier.fillMaxSize().silk().pointerInput(Unit) {}) { SettingsScreen(store, screen) { showsSettings = false } }
    }
}
