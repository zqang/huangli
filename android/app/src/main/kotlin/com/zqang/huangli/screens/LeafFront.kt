package com.zqang.huangli.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.coerceAtMost
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.FrameWidth
import com.zqang.huangli.design.Glyph
import com.zqang.huangli.design.Inked
import com.zqang.huangli.design.MaxType
import com.zqang.huangli.design.PrintRule
import com.zqang.huangli.design.SetType
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.ThinRule
import com.zqang.huangli.design.Vertical
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.isLargeType
import com.zqang.huangli.design.pageFrame
import com.zqang.huangli.design.paper
import com.zqang.huangli.design.typeScale
import com.zqang.huangli.model.*
import kotlin.math.max
import kotlin.math.min

/** Old almanacs have two inks: red for Sundays and holidays, black for all other days. */
@Composable
fun inkOf(day: Day, regions: Set<Region>): Color {
    val festive = Almanac.of(day).festivals.firstOrNull() in listOf("春节", "除夕")
    return if (day.weekday == 0 || festive || Holiday.on(day, regions).any { it.kind != Holiday.Kind.Work }) ink.inkRed else ink.inkBlack
}

/** What the day is: festivals, holidays, or the days to the next solar term. */
/** What the day is: festivals, holidays, or the days to the next solar term. A line does not break in the middle of 中国大陆. */
fun notesOf(almanac: Almanac, regions: Set<Region>): List<String> {
    val names = almanac.allNames.map(::say)
    val holidays = Holiday.on(almanac.day, regions).groupBy { it.name }.map { (name, group) ->
        val places = group.joinToString(t("、", ", ")) { it.region.label }.replace("中国大陆", "中\u2060国\u2060大\u2060陆")
        if (group[0].kind == Holiday.Kind.Work) t("${places}调休上班", "Work day in $places") else t("$places：$name", "$name, $places")
    }
    return (names + holidays).ifEmpty { listOf(almanac.nextTerm) }
}

/** The printed side of one day, set as a page of an old 黄历: the lunar day is the large one, and thin lines divide the page.
 * Its text follows the user's text size as far as one page has room. The back has the same facts up to the largest size.
 * With a very large text size the front is in large print, with fewer facts. The smallest screens have room only for that. */
@Composable
fun LeafFront(day: Day, store: Store) {
    val almanac = Almanac.of(day)
    val color = inkOf(day, store.regions)
    Inked(ink.inkBlack) {
        BoxWithConstraints(Modifier.fillMaxSize().paper().padding(start = 11.dp, end = 11.dp, top = 18.dp, bottom = 12.dp).pageFrame(ink.rule).padding(FrameWidth)) {
            val tall = maxHeight
            if (isLargeType || tall < 400.dp) SetType(if (tall > 530.dp) 1.94f else if (tall > 440.dp) 1.65f else 1.35f) { LargePrint(almanac, notesOf(almanac, store.regions), color, isShort = tall <= 530.dp) }
            else MaxType(if (tall > 530.dp) 1.35f else if (tall > 440.dp) 1.12f else 1f) { Column {
                SolarLine(almanac, notesOf(almanac, store.regions), color)
                ThinRule()
                val half = Modifier.height((tall * 0.40f).coerceAtMost(tall - 325.dp * typeScale).coerceAtLeast(90.dp)) // a short page keeps room for the terms
                if (isChinese) LunarDay(almanac, color, half) else EnglishLunarDay(almanac, color, half)
                PrintRule()
                Row(Modifier.weight(1f)) {
                    // Chinese reads from the right, so 宜 is on the right.
                    if (isChinese) { TermColumns("忌", almanac.ji); ThinRule(upright = true); TermColumns("宜", almanac.yi) }
                    else { TermList("宜", almanac.yi); ThinRule(upright = true); TermList("忌", almanac.ji) }
                }
                PrintRule()
                if (isChinese) HourTable(almanac.hours, day == Day.today) else LuckyHours(almanac, day == Day.today)
                ThinRule()
                LeafFooter(almanac)
            } }
        }
    }
}

/** For eyes that need very large text: the date, the lunar day, what the day is, and the first terms of 宜 and 忌.
 * A short screen has a smaller date and one note, so that the terms have their room. */
@Composable
private fun LargePrint(almanac: Almanac, notes: List<String>, color: Color, isShort: Boolean) = Column {
    val day = almanac.day
    Row(Modifier.fillMaxWidth().height(if (isShort) 66.dp else 88.dp).padding(horizontal = 12.dp), Arrangement.spacedBy(14.dp), Alignment.CenterVertically) {
        Song("${day.day}", if (isShort) 54 else 76, color = color, printed = true, lines = 1)
        Column(Modifier.weight(1f)) {
            Song(day.format("yyyy年M月", "MMM yyyy"), 15, Face.Black, color = color, shrinks = 0.6f)
            Song(day.weekdayName, 18, color = color, shrinks = 0.6f)
        }
    }
    ThinRule()
    Column(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp), Arrangement.spacedBy(2.dp), Alignment.CenterHorizontally) {
        Song(almanac.lunarDate, if (isChinese) 32 else 18, if (isChinese) Face.Brush else Face.Black, color = color, shrinks = 0.5f)
        for (note in notes.take(if (isShort) 1 else 2)) Song(note, 14, lines = 2, shrinks = 0.5f, align = TextAlign.Center)
    }
    PrintRule()
    if (isChinese) Row(Modifier.weight(1f)) { TermColumns("忌", almanac.ji, isTight = true); ThinRule(upright = true); TermColumns("宜", almanac.yi, isTight = true) }
    else {
        Row(Modifier.weight(1f)) { TermList("宜", almanac.yi, isWide = true) }
        ThinRule()
        Row(Modifier.weight(1f)) { TermList("忌", almanac.ji, isWide = true) }
    }
}

@Composable
private fun SolarLine(almanac: Almanac, notes: List<String>, color: Color) = Row(Modifier.fillMaxWidth().height(max(64f, 52 * typeScale).dp).padding(horizontal = 12.dp), Arrangement.spacedBy(11.dp), Alignment.CenterVertically) {
    val day = almanac.day
    Song("${day.day}", 46, color = color, printed = true, lines = 1)
    Column {
        Song(day.format("yyyy年M月", "MMM yyyy"), 18, Face.Black, color = color, lines = 1)
        Song(day.weekdayName, 17, Face.Regular, color = color, lines = 1)
    }
    Box(Modifier.weight(1f), Alignment.CenterEnd) { Song(notes.joinToString("\n"), 15, lines = 5, shrinks = 0.5f, align = TextAlign.End) }
}

/** The lunar day in the largest print of the page. The month is on its right, and the 干支 of year, month and day are on its left. */
@Composable
private fun LunarDay(almanac: Almanac, color: Color, modifier: Modifier) = BoxWithConstraints(modifier.fillMaxWidth()) {
    val w = maxWidth.value; val h = maxHeight.value
    val k = typeScale
    // One column when the page is deep enough for it. If not, three short ones from right to left.
    val isDeep = h >= 17 * k * 12
    val small = min(19 * k, h / if (isDeep) 12 else 4)
    val pillars = listOf("${almanac.ganZhiYear}年", "${almanac.ganZhiMonth}月", "${almanac.ganZhiDay}日")
    val large = min(w * 0.36f, (h - 10) / 1.9f)
    Row {
        if (isDeep) Column(Modifier.width(46.dp).fillMaxHeight(), Arrangement.spacedBy((small * 0.7f).dp, Alignment.CenterVertically), Alignment.CenterHorizontally) { for (p in pillars) Vertical(p, small) }
        else Row(Modifier.width((small * 3.6f + 16).dp).fillMaxHeight(), Arrangement.spacedBy((small * 0.3f).dp, Alignment.CenterHorizontally), Alignment.CenterVertically) { for (p in pillars.reversed()) Vertical(p, small) }
        ThinRule(upright = true)
        Column(Modifier.weight(1f).fillMaxHeight(), Arrangement.Center, Alignment.CenterHorizontally) {
            for (c in almanac.lunar.dayInChinese) Glyph(c, large, Face.Brush, color, pitch = 0.94f)
        }
        ThinRule(upright = true)
        Box(Modifier.width(56.dp).fillMaxHeight().padding(top = 14.dp), Alignment.TopCenter) { Vertical(almanac.monthName, min(33f, h / 5.6f), Face.Brush, color = color) }
    }
}

/** The same facts for an English page: the number of the lunar day, and below it the year, month and day by element and animal. */
@Composable
private fun EnglishLunarDay(almanac: Almanac, color: Color, modifier: Modifier) = BoxWithConstraints(modifier.fillMaxWidth()) {
    val h = maxHeight.value
    val k = typeScale
    val isShort = h < 170 // then the month stands beside the number
    val large = if (isShort) h - 56 * k else min(maxWidth.value * 0.46f, (h - 98 * k) * 1.05f)
    Column {
        val month: @Composable () -> Unit = { Song(almanac.monthName, 19, Face.Regular, color = color, lines = 1) }
        Column(Modifier.weight(1f).fillMaxWidth(), Arrangement.Center, Alignment.CenterHorizontally) {
            if (!isShort) month()
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) { if (isShort) month(); Box(Modifier.height(large.dp).wrapContentSize(Alignment.Center, unbounded = true)) { Song("${almanac.lunar.day}", large, color = color, printed = true, lines = 1) } }
        }
        ThinRule()
        Row(Modifier.height(50.dp * k)) {
            Pillar("Year", almanac.ganZhiYear); ThinRule(upright = true); Pillar("Month", almanac.ganZhiMonth); ThinRule(upright = true); Pillar("Day", almanac.ganZhiDay)
        }
    }
}

@Composable
private fun RowScope.Pillar(name: String, pair: String) = Column(Modifier.weight(1f).fillMaxHeight().padding(horizontal = 4.dp), Arrangement.Center, Alignment.CenterHorizontally) {
    Song(name, 14, Face.Regular, color = ink.inkSoft, lines = 1)
    Song(sayPillar(pair), 16, shrinks = 0.7f)
}

private const val MARK = 30f

/** 宜 or 忌, cut white into a small block. It stands at the head of its list. */
@Composable
private fun Mark(word: String) = Box((if (isChinese) Modifier.size(MARK.dp * typeScale) else Modifier.height(MARK.dp * typeScale)).background(if (word == "宜") ink.sealRed else ink.inkBlack), Alignment.Center) {
    val color = if (word == "宜") ink.sealText else ink.paper
    if (isChinese) Song(word, 21, Face.Brush, color = color, lines = 1)
    else Song(if (word == "宜") "Good for" else "Avoid", 17, Face.Black, Modifier.padding(horizontal = 10.dp), color, lines = 1)
}

@Composable
private fun RowScope.TermList(mark: String, all: List<String>, isWide: Boolean = false) = BoxWithConstraints(Modifier.weight(1f).fillMaxHeight().padding(start = 12.dp, end = 8.dp, top = 12.dp)) {
    val terms = all.orNothing()
    val pitch = (if (isWide) 23.dp else 26.dp) * typeScale
    val room = ((maxHeight - MARK.dp * typeScale - 6.dp) / pitch).toInt()
    // Wide, the number of the other terms stands beside the mark. If not, it takes the last line.
    val shown = if (terms.size <= room) terms else terms.take((if (isWide) room else room - 1).coerceAtLeast(1))
    val more = "+${terms.size - shown.size} on the back"
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
            Mark(mark)
            if (isWide && terms.size > shown.size) Song(more, 12, Face.Regular, color = ink.inkSoft, shrinks = 0.7f)
        }
        Column {
            for (term in shown) Box(Modifier.height(pitch), Alignment.CenterStart) { Song(say(term), 18, shrinks = 0.45f) }
            if (!isWide && terms.size > shown.size) Song(more, 15, Face.Regular, color = ink.inkSoft, shrinks = 0.7f)
        }
    }
}

/** Fills each column until the next term does not fit. [depth] is the height of a column in characters, and [head] is what the mark takes from the first one. */
fun setColumns(terms: List<String>, depth: Float, head: Float = 0f): List<List<String>> = buildList<MutableList<String>> {
    for (term in terms) {
        val used = lastOrNull()?.fold(if (size == 1) head else 0f) { sum, it -> sum + it.length + 0.5f } ?: Float.POSITIVE_INFINITY
        if (used + term.length <= depth) last() += term else add(mutableListOf(term))
    }
}

/** Terms in columns from top to bottom, and the columns from right to left, with a line between two columns. */
@Composable
private fun RowScope.TermColumns(mark: String, given: List<String>, isTight: Boolean = false) = BoxWithConstraints(Modifier.weight(1f).fillMaxHeight()) {
    val k = typeScale
    val pitch = (if (isTight) 24 else 29) * k; val line = 21 * k // large print puts the columns nearer to each other
    val terms = given.orNothing(); val all = setColumns(terms, (maxHeight.value - 20) / line, MARK / 21 + 0.5f)
    val room = ((maxWidth.value - 12 * k) / pitch).toInt().coerceAtLeast(1)
    // The last column says how many terms are only on the back.
    val shown = if (all.size <= room) all else all.take(room - 1)
    val left = terms.size - shown.sumOf { it.size }
    Row(Modifier.fillMaxSize(), Arrangement.End) {
        if (left > 0) Box(Modifier.width(pitch.dp).padding(top = 10.dp), Alignment.TopCenter) { Vertical("背面${left}项", line * 0.72f, Face.Regular, color = ink.inkSoft) }
        for ((i, column) in shown.withIndex().reversed()) {
            ThinRule(upright = true, alpha = 0.55f)
            Column(Modifier.width((pitch - 0.6f + if (i == 0) 12 * k else 0f).dp).padding(top = 10.dp), Arrangement.spacedBy((line / 2).dp), Alignment.CenterHorizontally) {
                if (i == 0) Mark(mark)
                for (term in column) Vertical(term, line / 1.1f)
            }
        }
    }
}

/** The twelve two-hour periods. The one of now is cut white into a block. */
@Composable
private fun HourTable(hours: List<Almanac.Hour>, isToday: Boolean) = Row(Modifier.fillMaxWidth().height(53.dp * typeScale)) {
    val size = 17 * typeScale
    for (hour in hours) {
        val isNow = isToday && hour.index == Almanac.currentHourIndex
        val now = if (hour.isLucky) ink.sealText else ink.paper
        Column(
            Modifier.weight(1f).fillMaxHeight().then(if (isNow) Modifier.background(if (hour.isLucky) ink.sealRed else ink.inkBlack) else Modifier),
            Arrangement.Center, Alignment.CenterHorizontally,
        ) {
            Glyph(hour.zhi[0], size, Face.Bold, if (isNow) now else ink.inkBlack, 1.4f)
            Glyph(if (hour.isLucky) '吉' else '凶', size, if (hour.isLucky) Face.Black else Face.Regular, if (isNow) now else if (hour.isLucky) ink.inkRed else ink.inkSoft, 1.4f)
        }
    }
}

/** The lucky hours of an English page. The block says how the hour of now is. */
@Composable
private fun LuckyHours(almanac: Almanac, isToday: Boolean) = Row(Modifier.fillMaxWidth().height(53.dp * typeScale), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
    Column(Modifier.weight(1f).padding(start = 12.dp)) {
        Song("Lucky hours", 14, Face.Regular, color = ink.inkSoft, lines = 1)
        Song(almanac.luckyTimes, 19, Face.Black, color = ink.inkRed, shrinks = 0.6f)
    }
    if (isToday) {
        val isLucky = almanac.hours[Almanac.currentHourIndex].isLucky
        val color = if (isLucky) ink.sealText else ink.paper
        Column(Modifier.width(84.dp).fillMaxHeight().background(if (isLucky) ink.sealRed else ink.inkBlack), Arrangement.Center, Alignment.CenterHorizontally) {
            Song("Now", 14, Face.Regular, color = color, lines = 1)
            Song(if (isLucky) "Lucky" else "Unlucky", 17, Face.Black, Modifier.padding(horizontal = 4.dp), color, shrinks = 0.7f)
        }
    }
}

@Composable
private fun LeafFooter(almanac: Almanac) = Row(Modifier.fillMaxWidth()) {
    val l = almanac.lunar
    Fact(t("冲", "Clash"), l.dayChongShengXiao)
    Fact(t("煞", "Avoid"), l.daySha)
    Fact(t("喜神", "Joy"), l.dayPositionXiDesc)
    Fact(t("财神", "Wealth"), l.dayPositionCaiDesc)
    Spacer(Modifier.width(38.dp)) // the lifted corner
}

@Composable
private fun RowScope.Fact(name: String, value: String) = Column(Modifier.weight(1f).padding(horizontal = 2.dp, vertical = 4.dp), horizontalAlignment = Alignment.CenterHorizontally) {
    Song(name, if (isChinese) 15 else 14, Face.Regular, color = ink.inkSoft, shrinks = 0.6f)
    Song(say(value), if (isChinese) 19 else 17, Face.Black, shrinks = 0.6f)
}
