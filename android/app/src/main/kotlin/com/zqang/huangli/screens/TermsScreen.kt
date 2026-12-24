package com.zqang.huangli.screens

import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.BelowRail
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Choice
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Option
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.PrintRule
import com.zqang.huangli.design.RedCard
import com.zqang.huangli.design.Roller
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.Vertical
import com.zqang.huangli.design.brushCircle
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.isLargeType
import com.zqang.huangli.design.tick
import com.zqang.huangli.model.*
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/** [clock] is the time at which a solar term starts. A festival has its lunar date instead. */
private data class Entry(val day: Day, val name: String, val clock: String? = null) {
    val detail get() = clock ?: Almanac.of(day).lunarDate

    /** The season of the day after, because a season can start late in the evening. */
    val season = Almanac.of(day + 1).season
}

@Composable private fun Entry.color() = listOf(ink.inkGreen, ink.inkRed, ink.inkEarth, ink.inkBlue)[season]

/** The year as a wheel, as almanacs print the 24 节气: winter solstice at the bottom, summer solstice at the top. */
@Composable
fun TermsScreen(today: Day, open: (Day) -> Unit, back: () -> Unit) {
    var showsFestivals by rememberSaveable { mutableStateOf(false) }
    // Late in December the next term is already in the next year.
    var year by rememberSaveable { mutableIntStateOf(Almanac.of(today).lunar.nextJieQi.solar.year) }
    var entries by remember { mutableStateOf(emptyList<Entry>()) }
    var chosen by remember { mutableStateOf<Entry?>(null) }
    LaunchedEffect(year, showsFestivals) {
        // A flick passes many years. Only the one it stops on is worked out.
        if (entries.isNotEmpty()) delay(160)
        entries = if (showsFestivals) Almanac.festivals(year).map { (day, name) -> Entry(day, name) } else Almanac.terms(year).map { Entry(it.day, it.name, it.clock) }
        chosen = entries.firstOrNull { it.day >= today } ?: entries.last()
    }
    Board("节气与节日", "Terms and festivals", { BackTo(Screen.More, back) }) {
        RedCard(modifier = BelowRail) {
            val roller: @Composable () -> Unit = { Roller(t("年份", "Year"), Day.first.year..Day.last.year, year, { year = it }, Modifier.width(108.dp), 32) }
            val choice: @Composable (Modifier) -> Unit = { Choice(listOf(Option(false, "二十四节气", "Solar terms"), Option(true, "传统节日", "Festivals")), showsFestivals, { v -> showsFestivals = v }, it, ink.straw, 120.dp) }
            if (isLargeType) { roller(); choice(Modifier) } else Row(horizontalArrangement = Arrangement.spacedBy(18.dp), verticalAlignment = Alignment.CenterVertically) { roller(); choice(Modifier.weight(1f)) }
        }
        Sheet {
            chosen?.takeIf { !isLargeType }?.let { YearWheel(entries, today, it, { e -> chosen = e }, open); PrintRule() }
            BoxWithConstraints {
                val columns = (maxWidth / ((if (isChinese || !showsFestivals) 136 else 240).dp * LocalDensity.current.fontScale)).toInt().coerceIn(1, 3)
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    for (row in entries.chunked(columns)) Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                        for (e in row) Press({ open(e.day) }, Modifier.weight(1f).semantics(mergeDescendants = true) {}) {
                            Row(Modifier.fillMaxWidth().heightIn(min = 46.dp), Arrangement.spacedBy(6.dp)) {
                                Box(Modifier.weight(1f)) { Song(say(e.name), if (isChinese) 18 else 16, color = e.color()) }
                                Column(horizontalAlignment = Alignment.End) { Song(e.day.shortDate, 16, Face.Regular); Note(e.detail) }
                            }
                        }
                        repeat(columns - row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
            }
            if (!showsFestivals) Note(t("时间是东八区时间，适用于马来西亚、新加坡和中国。", "Times are UTC+8, for Malaysia, Singapore and China."))
        }
    }
}

@Composable
private fun YearWheel(entries: List<Entry>, today: Day, chosen: Entry, choose: (Entry) -> Unit, open: (Day) -> Unit) = BoxWithConstraints(Modifier.fillMaxWidth().padding(horizontal = 5.dp, vertical = 10.dp).aspectRatio(1f)) {
    val view = LocalView.current
    val hasTerms = entries.size == 24
    val r = constraints.maxWidth / 2f
    val dp = r * 2 / maxWidth.value
    val step = 2 * PI.toFloat() / entries.size
    // The last entry of the year is at the bottom, and the year runs clockwise.
    fun angle(i: Float) = PI.toFloat() / 2 + (i + 1) * step
    fun at(i: Float, radius: Float) = Offset(r + cos(angle(i)) * radius, r + sin(angle(i)) * radius)
    val black = ink.inkBlack; val paper = ink.paper
    val colors = entries.map { it.color() }
    Canvas(Modifier.fillMaxSize()) {
        // The edge of the plate, as on the zodiac compass.
        drawCircle(black, r + 6 * dp, style = Stroke(2 * dp)); drawCircle(black, r + 2 * dp, style = Stroke(0.6f * dp))
        val ring = r - 72 * dp
        for (i in entries.indices) drawArc(colors[i], Math.toDegrees(angle(i.toFloat()).toDouble()).toFloat(), Math.toDegrees(step.toDouble()).toFloat() + 0.2f, false, Offset(r - ring, r - ring), Size(ring * 2, ring * 2), style = Stroke(5 * dp))
        val i = entries.indexOfLast { it.day <= today }
        if (i >= 0 && today.year == chosen.day.year) {
            val next = entries.getOrNull(i + 1)?.day ?: Day(today.year + 1, 1, 5)
            val p = at(i + (today - entries[i].day).toFloat() / (next - entries[i].day).coerceAtLeast(1), ring)
            drawCircle(paper, 8 * dp, p); drawCircle(black, 7 * dp, p)
        }
    }
    val size = min(15.5f, r / dp * 0.09f)
    // The table below has the same facts in order.
    for ((i, e) in entries.withIndex()) {
        // Each month has two solar terms, so its name goes between them.
        if (hasTerms && i % 2 == 0) at(i + 0.5f, r - 55 * dp).let { p -> Song(e.day.format("M月", "MMM"), 12.5f, Face.Regular, Modifier.middleAt(p.x, p.y).clearAndSetSemantics {}, ink.inkSoft, printed = true, lines = 1) }
        val isChosen = e == chosen
        val drawn by animateFloatAsState(if (isChosen) 1f else 0f, tween(if (isChosen) 320 else 0))
        val mark = ink.inkRed
        val p = at(i.toFloat(), r - (if (hasTerms) 23 else 32) * dp)
        Press({ if (!isChosen) { view.tick(); choose(e) } }, Modifier.middleAt(p.x, p.y).size(if (hasTerms) 38.dp else 62.dp, 44.dp).clearAndSetSemantics {}, align = Alignment.Center) {
            Box(Modifier.fillMaxSize().drawWithContent { drawContent(); brushCircle(mark, drawn, if (hasTerms) (-2).dp else (-5).dp) }, Alignment.Center) {
                val face = if (isChosen) Face.Black else Face.Bold
                // English names have no room, so the plate has the dates.
                if (!isChinese) Song(if (hasTerms) "${e.day.day}" else e.day.shortDate, if (hasTerms) 19 else 15, face, color = colors[i], printed = true, lines = 1)
                else if (hasTerms) Vertical(e.name, size, face, color = colors[i], pitch = 1.16f)
                else Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Song(e.name, size, face, color = colors[i], printed = true, lines = 1); Song(e.day.shortDate, 12.5f, Face.Regular, color = ink.inkSoft, printed = true, lines = 1)
                }
            }
        }
    }
    Crossfade(chosen, Modifier.align(Alignment.Center), tween(320)) { e ->
        Press({ open(e.day) }, Modifier.semantics(mergeDescendants = true) {}, align = Alignment.Center) {
            Column(Modifier.width(((r / dp - 80) * 1.7f).dp), Arrangement.spacedBy(2.dp), Alignment.CenterHorizontally) {
                val away = e.day - today
                Song(say(e.name), if (isChinese) min(34f, r / dp * 0.19f) else min(23f, r / dp * 0.13f), Face.Black, color = e.color(), align = TextAlign.Center, printed = true, lines = 2)
                Song(if (isChinese || hasTerms) "${e.day.shortDate} ${e.detail}" else e.detail, 16, printed = true, shrinks = 0.7f)
                if (away >= 0) Song(if (away == 0) t("今天", "Today") else t("还有${away}天", "in $away days"), 15, Face.Regular, printed = true, lines = 1)
                Song(t("翻到这天", "Open"), 16, Face.Black, Modifier.padding(top = 4.dp), ink.inkRed, printed = true, lines = 1)
            }
        }
    }
}
