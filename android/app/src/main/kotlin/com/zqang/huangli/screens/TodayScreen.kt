package com.zqang.huangli.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.zqang.huangli.design.DateRollers
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.Header
import com.zqang.huangli.design.LabelButton
import com.zqang.huangli.design.RedCard
import com.zqang.huangli.design.RisingSlip
import com.zqang.huangli.design.SlipButton
import com.zqang.huangli.design.Song
import com.zqang.huangli.model.*

@Composable
fun TodayScreen(day: Day, today: Day, store: Store, onDay: (Day) -> Unit) {
    var showsPicker by rememberSaveable { mutableStateOf(false) }
    val (zh, en) = Almanac.of(day).yearTitle
    Column(Modifier.fillMaxSize()) {
        // The leaf is later in the column, so a torn one passes in front of the thread.
        Header(zh, en) {
            RisingSlip(day != today) { SlipButton("今天", "Today") { onDay(today) } }
            SlipButton("日期", "Date", spoken = t("选日期", "Choose a date")) { showsPicker = true }
        }
        LeafStack(day, store, onDay, Modifier.weight(1f).padding(horizontal = 16.dp).padding(bottom = 22.dp))
    }
    if (showsPicker) DateJump(day, { showsPicker = false }) { onDay(it); showsPicker = false }
}

/** Jump by solar date. The lunar date of the choice shows below the rollers. */
@Composable
private fun DateJump(day: Day, close: () -> Unit, open: (Day) -> Unit) = Dialog(close, DialogProperties(usePlatformDefaultWidth = false)) {
    var choice by remember { mutableStateOf(day) }
    RedCard(18.dp, Modifier.padding(horizontal = 16.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { DateRollers(choice, { choice = it }) }
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            Song(choice.weekdayName)
            Song(t("${Almanac.of(choice).ganZhiYear}年 ${Almanac.of(choice).lunarDate}", Almanac.of(choice).lunarDate), 22, Face.Black)
        }
        LabelButton(t("翻到这天", "Open this day")) { open(choice) }
    }
}
