package com.zqang.huangli.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.nlf.calendar.Lunar
import com.nlf.calendar.LunarMonth
import com.nlf.calendar.util.LunarUtil
import com.zqang.huangli.design.BelowRail
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.HangingPress
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.PrintRule
import com.zqang.huangli.design.RedCard
import com.zqang.huangli.design.Roller
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.Stitching
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.isLargeType
import com.zqang.huangli.design.liesOnBoard
import com.zqang.huangli.design.paper
import com.zqang.huangli.design.worn
import com.zqang.huangli.model.*

/** [isShort]: the lunar month has 29 days, so day 30 moves to day 29. */
class Match(val day: Day, val isShort: Boolean)

fun lunarBirthdays(month: Int, dayOfMonth: Int, today: Day): List<Match> = (today.year - 1..today.year + 10).mapNotNull { year ->
    val length = LunarMonth.fromYm(year, month)?.dayCount ?: return@mapNotNull null
    val day = Lunar.fromYmdHms(year, month, minOf(dayOfMonth, length), 0, 0, 0).solar.toDay()
    Match(day, dayOfMonth > length).takeIf { day >= today }
}

/** Where one lunar date falls in each of the next years, for lunar birthdays and death anniversaries. */
@Composable
fun ConvertScreen(today: Day, store: Store, open: (Day) -> Unit, back: () -> Unit) = Board("农历生日", "Lunar birthday", { BackTo(Screen.More, back) }) {
    val (month, dayOfMonth) = store.lunarBirthday
    RedCard(modifier = BelowRail) {
        Song(t("农历哪一天？", "Which lunar date?"), 24, Face.Brush)
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Roller(t("农历月", "Lunar month"), 1..12, month, { store.lunarBirthday = it to store.lunarBirthday.second }, Modifier.weight(1f), 25, Face.Black) { t(Almanac.monthName(it), "Month $it") }
            Roller(t("农历日", "Lunar day"), 1..30, dayOfMonth, { store.lunarBirthday = store.lunarBirthday.first to it }, Modifier.weight(1f), 25, Face.Black) { t(LunarUtil.DAY[it], "Day $it") }
        }
    }
    val matches = lunarBirthdays(month, dayOfMonth, today)
    val perRow = if (isLargeType) 1 else 3
    matches.firstOrNull()?.let { NextLeaf(it, it.day - today, store) { open(it.day) } }
    for (row in matches.drop(1).chunked(perRow)) Column {
        Stitching(Modifier.zIndex(1f), 12.dp)
        Row(Modifier.offset(y = (-2).dp).padding(horizontal = 10.dp), Arrangement.spacedBy(10.dp)) {
            for (match in row) HangingPress({ open(match.day) }, Modifier.weight(1f)) { SmallLeaf(match, store) }
            repeat(perRow - row.size) { Spacer(Modifier.weight(1f)) }
        }
    }
    Note(t("遇到闰月，按第一个月算。有的农历月只有廿九，三十生日的人就在廿九过。", "In a leap month year, the first of the two months counts. Some lunar months have only 29 days, and then day 30 moves to day 29."),
        Modifier.padding(horizontal = 8.dp), ink.straw)
}

/** The next one, large, with the days that are left. */
@Composable
private fun NextLeaf(match: Match, away: Int, store: Store, open: () -> Unit) = HangingPress(open) {
    val color = inkOf(match.day, store.regions)
    Sheet {
        val number: @Composable () -> Unit = { Song("${match.day.day}", 88, modifier = Modifier.widthIn(min = 112.dp), color = color, printed = true, lines = 1) }
        val facts: @Composable (Modifier) -> Unit = {
            Column(it, Arrangement.spacedBy(3.dp)) {
                Song(match.day.monthAndYear, 20, Face.Black, color = color)
                Song(match.day.weekdayName, 17, Face.Regular)
                PrintRule(color = color)
                Song(if (away == 0) t("就是今天", "Today") else t("还有${away}天", "In $away days"), 17, Face.Black)
                if (match.isShort) Note(t("这个月只有廿九", "This lunar month has 29 days"))
            }
        }
        if (isLargeType) { number(); facts(Modifier) } else Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) { number(); facts(Modifier.weight(1f)) }
    }
}

/** One year of the lunar date as a small calendar leaf. */
@Composable
private fun SmallLeaf(match: Match, store: Store) {
    val color = inkOf(match.day, store.regions)
    Column(Modifier.fillMaxWidth().liesOnBoard().paper().worn().padding(bottom = 4.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.fillMaxWidth().height(24.dp).background(color), Alignment.Center) { Song("${match.day.year}", 15, color = ink.paper, printed = true, lines = 1) }
        Song("${match.day.day}", 44, color = color, printed = true, lines = 1)
        Song(match.day.format("M月", "MMMM"), 15, color = color, shrinks = 0.7f)
        Song(match.day.weekdayName, 14, Face.Regular, color = ink.inkSoft, shrinks = 0.7f)
        Song(if (match.isShort) t("过廿九", "on day 29") else " ", 12, Face.Regular, color = ink.inkRed, printed = true, lines = 1)
    }
}
