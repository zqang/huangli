package com.zqang.huangli.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.layout.layout
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.MaxType
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.PrintRule
import com.zqang.huangli.design.RisingSlip
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.SlipButton
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.clearAndSetSemanticsLabel
import com.zqang.huangli.design.frame
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.typeScale
import androidx.compose.ui.text.style.TextAlign
import com.zqang.huangli.model.*
import kotlinx.coroutines.launch

@Composable
fun MonthScreen(day: Day, today: Day, store: Store, open: (Day) -> Unit) {
    val pager = rememberPagerState(Month(day).index - Month.first.index) { Month.COUNT }
    val scope = rememberCoroutineScope()
    val shown = Month(Month.first.index + pager.currentPage)
    val now = Month(today)
    LaunchedEffect(day) { pager.scrollToPage(Month(day).index - Month.first.index) }
    val (zh, en) = Almanac.of(shown.firstDay + 14).yearTitle
    Board(zh, en, slips = {
        RisingSlip(shown != now) { SlipButton("本月", "This month") { scope.launch { pager.animateScrollToPage(now.index - Month.first.index) } } }
    }) {
        Sheet {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Song("${shown.month}", 72, modifier = Modifier.alignByBaseline(), printed = true, lines = 1)
                Song(t("${shown.year}年", shown.firstDay.monthAndYear), 22, Face.Black, Modifier.alignByBaseline().weight(1f), shrinks = 0.5f)
            }
            // The grid reaches to the inner line of the border.
            HorizontalPager(pager, Modifier.layout { grid, limits ->
                val extra = 13.dp.roundToPx()
                val placed = grid.measure(limits.copy(minWidth = limits.maxWidth + extra * 2, maxWidth = limits.maxWidth + extra * 2))
                layout(limits.maxWidth, placed.height) { placed.place(-extra, 0) }
            }, key = { it }, verticalAlignment = Alignment.Top) { MonthGrid(Month(Month.first.index + it), today, store, open) }
            MonthNotes(shown, store, open)
        }
    }
}

@Composable
private fun MonthGrid(month: Month, today: Day, store: Store, open: (Day) -> Unit) = MaxType(1.24f) { // seven columns have no more room
    // Sunday first, as wall calendars print it.
    val blanks = month.firstDay.weekday
    // Four, five or six weeks fill the same sheet, so a swipe does not move what is below.
    val weeks = (blanks + month.length + 6) / 7
    // An English name of a festival needs two lines.
    val row = ((6 * (if (isChinese) 70f else 78f) * typeScale - weeks * 2) / weeks).dp
    Column(Modifier.padding(horizontal = 3.dp)) {
        WeekdayRow()
        Spacer(Modifier.height(4.dp))
        for (week in 0 until weeks) Row(Modifier.padding(bottom = 2.dp)) {
            for (i in 0..6) {
                val day = month.firstDay + (week * 7 + i - blanks)
                Box(Modifier.weight(1f).height(row)) { if (Month(day) == month) MonthCell(day, day == today, store) { open(day) } }
            }
        }
    }
}

/** Sunday first, and only Sunday in red. */
@Composable
fun WeekdayRow() = Row {
    for (i in 0..6) Box(Modifier.weight(1f), Alignment.Center) {
        Song((Day(2023, 1, 1) + i).format("EEEEE", "EEE"), 15, color = if (i == 0) ink.inkRed else ink.inkBlack, shrinks = 0.6f) // a Sunday
    }
}

@Composable
private fun MonthCell(day: Day, isToday: Boolean, store: Store, open: () -> Unit) {
    val almanac = Almanac.of(day)
    val holidays = Holiday.on(day, store.regions)
    val color = inkOf(day, store.regions)
    val rule = ink.rule.copy(alpha = 0.55f)
    val spoken = (listOf(day.spoken, almanac.lunarDate) + almanac.festivals.map(::say) + holidays.map { "${it.region.label} ${if (it.kind == Holiday.Kind.Work) t("调休上班", "work day") else it.name}" }).joinToString()
    Press(open, Modifier.fillMaxSize().clearAndSetSemanticsLabel(spoken, open).drawWithContent {
        drawContent()
        drawRect(rule, Offset(0f, -1.4.dp.toPx()), Size(size.width, 0.6.dp.toPx()))
        if (isToday) { frame(color, 1.5.dp, 1.dp); frame(color, 0.5.dp, (-1.5).dp) }
    }) {
        Column(Modifier.fillMaxWidth().padding(top = 1.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Song("${day.day}", 26, color = color, lines = 1)
            val isSpecial = almanac.gridLabelIsSpecial
            // One line or more, the dates stay in line.
            Box(if (isChinese) Modifier else Modifier.height(29.dp * typeScale).padding(horizontal = 1.dp)) {
                Song(almanac.gridLabel, if (isSpecial && !isChinese) 11 else 14, if (isSpecial) Face.Black else Face.Regular, color = if (isSpecial) color else ink.inkSoft,
                    align = TextAlign.Center, lines = if (isChinese) 1 else 3, shrinks = 0.6f)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(1.dp)) {
                for (h in holidays) { val isWork = h.kind == Holiday.Kind.Work; Song(if (isWork) t("班", "W") else h.region.mark, 12.5f, Face.Black, color = if (isWork) ink.inkBlack else ink.inkRed, lines = 1) }
            }
        }
    }
}

private data class NoteLine(val day: Day, val end: Day, val title: String, val detail: String) {
    val dates get() = if (end == day) "${day.day}" else "${day.day}–${end.day}"
}

/** Festivals, solar terms and public holidays of the month, in date order. A holiday that runs over several days is one line. */
private fun notes(month: Month, regions: Set<Region>): List<NoteLine> {
    val lines = mutableListOf<NoteLine>()
    for (day in month.days) {
        val terms = Almanac.of(day).allNames.map { NoteLine(day, day, say(it), "") }
        val holidays = Holiday.on(day, regions).groupBy { "${it.kind}${it.name}" }.toSortedMap().values.map { same ->
            val status = if (same[0].kind == Holiday.Kind.Work) t("调休上班", "work day") else t("公共假期", "public holiday")
            val caution = if (same.any { it.tentative }) t("，马来西亚日期可能更改", ". Malaysia may change the date.") else ""
            NoteLine(day, day, same[0].name, "${listed(same.map { it.region.label })} $status$caution")
        }
        for (note in terms + holidays) {
            val i = lines.indexOfLast { it.title == note.title && it.detail == note.detail && it.end + 1 == note.day }
            if (i >= 0) lines[i] = lines[i].copy(end = note.day) else lines += note
        }
    }
    return lines
}

@Composable
private fun MonthNotes(month: Month, store: Store, open: (Day) -> Unit) = Column {
    PrintRule()
    Spacer(Modifier.height(8.dp))
    for (note in notes(month, store.regions)) Press({ open(note.day) }, Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}) {
        Row(Modifier.fillMaxWidth().heightIn(min = 46.dp).padding(vertical = 2.dp), Arrangement.spacedBy(14.dp)) {
            Song(note.dates, 22, modifier = Modifier.width(56.dp).alignByBaseline(), color = inkOf(note.day, store.regions), printed = true, lines = 1)
            Column(Modifier.weight(1f).alignByBaseline()) { Song(note.title); if (note.detail.isNotEmpty()) Note(note.detail) }
        }
    }
    if (month.year !in Holiday.years && (Region.malaysia in store.regions || Region.singapore in store.regions))
        Note(t("马来西亚和新加坡的假期目前只有2027年的官方名单。", "Malaysia and Singapore holidays are in the app for 2027 only, from the official lists."), Modifier.padding(top = 8.dp))
}
