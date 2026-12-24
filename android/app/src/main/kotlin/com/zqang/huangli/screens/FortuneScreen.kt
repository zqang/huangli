package com.zqang.huangli.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.ColumnRow
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.HangingPress
import com.zqang.huangli.design.MaxType
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.PrintRule
import com.zqang.huangli.design.RedCard
import com.zqang.huangli.design.Seal
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.SlipButton
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.Sound
import com.zqang.huangli.design.Stamped
import com.zqang.huangli.design.brushCircle
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.reducesMotion
import com.zqang.huangli.design.thud
import com.zqang.huangli.model.*
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

@Composable
fun FortuneScreen(today: Day, store: Store, showsChart: Boolean, onChart: (Boolean) -> Unit) = AnimatedContent(
    store.birth.takeIf { showsChart },
    transitionSpec = {
        val side = if (targetState != null) 1 else -1
        (slideInHorizontally(tween(340)) { it * side / 3 } + fadeIn(tween(240))) togetherWith (slideOutHorizontally(tween(340)) { -it * side / 3 } + fadeOut(tween(160)))
    },
) { chart -> if (chart != null) ChartScreen(chart) { onChart(false) } else FortunePage(today, store) { onChart(true) } }

@Composable
private fun FortunePage(today: Day, store: Store, openChart: () -> Unit) {
    var isEditing by rememberSaveable { mutableStateOf(false) }
    val scroll = rememberScrollState()
    val birth = store.birth
    val showsCard = birth == null || isEditing
    LaunchedEffect(isEditing) { scroll.animateScrollTo(0) }
    Board("今日运势", "Today's fortune", scroll = scroll, slips = {
        if (birth != null) SlipButton(if (isEditing) "取消" else "生辰", if (isEditing) "Cancel" else "Birth date", spoken = if (isEditing) t("取消", "Cancel") else t("改生辰", "Edit birth date")) { isEditing = !isEditing }
    }) {
        AnimatedVisibility(showsCard) { BirthCard(birth, today) { store.birth = it; isEditing = false } }
        if (birth != null && !showsCard) {
            FortuneSheet(birth, today)
            HangingPress(openChart) {
                RedCard {
                    MaxType(1.5f) {
                        Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(16.dp), Alignment.CenterVertically) {
                            if (isChinese) {
                                Song("我的八字", 24, Face.Brush, Modifier.weight(1f))
                                for (pillar in birth.pillars) Column { pillar.forEach { Song("$it", 26, Face.Brush) } }
                            } else Column(Modifier.weight(1f), Arrangement.spacedBy(4.dp)) { Song("My birth chart", 21, Face.Black); Song(birth.spokenPillars, 16, Face.Regular) }
                        }
                    }
                }
            }
        }
        ZodiacSheet(today, birth?.zodiacIndex)
    }
}

/** Cinnabar on yellow paper. The verdicts are stamped one after another, and only once: a second visit finds the seals dry. */
@Composable
private fun FortuneSheet(birth: Birth, day: Day) {
    val f = Fortune(birth, day); val a = Almanac.of(day)
    val view = LocalView.current
    val reduce = reducesMotion(LocalContext.current)
    var stamped by rememberSaveable(birth, day.jdn) { mutableIntStateOf(0) }
    LaunchedEffect(birth, day) {
        if (stamped > 0) { stamped = 5; return@LaunchedEffect }
        if (reduce) { stamped = 5; return@LaunchedEffect }
        delay(250)
        repeat(5) { stamped++; Sound.stamp(); view.thud(); delay(170) }
    }
    Sheet(18.dp, ink.talisman, ink.cinnabar, ink.cinnabar) {
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            Column(Modifier.weight(1f), Arrangement.spacedBy(6.dp)) {
                Song(t("${a.lunarDate} ${a.ganZhiDay}日", "${a.lunarDate}. ${sayPillar(a.ganZhiDay)} day"), 16)
                Song(f.headline, if (isChinese) 30 else 25, if (isChinese) Face.Brush else Face.Black)
            }
            Stamped(stamped > 0, -6f) { Seal(f.verdict.seal, 78f) }
        }
        Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
            for (area in Fortune.Area.entries) Row(Modifier.semantics(mergeDescendants = true) {}, Arrangement.spacedBy(14.dp), Alignment.CenterVertically) {
                Column(Modifier.weight(1f), Arrangement.spacedBy(2.dp)) { Song(t(area.zh, area.en), 18, Face.Black); Song(f.advice(area), 17, Face.Regular) }
                Stamped(stamped > area.ordinal + 1, listOf(3f, -4f, 2f, -2f)[area.ordinal]) { Seal(f.grade(area).seal) }
            }
        }
        PrintRule(color = ink.cinnabar)
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            val l = a.lunar
            Fact(t("为什么", "Why"), t("今天天干${l.dayGan}是你的${f.god}；日支${l.dayZhi}与你的生肖${f.relation.zh}。${f.relation.advice}",
                "${sayStem(l.dayGan)} is the element of the day. It is your star of ${f.godEnglish}. The day and your sign, the ${Zodiac.name(birth.zodiacIndex)}: ${f.relation.en.lowercase()}. ${f.relation.advice}"))
            FactRow(t("幸运色", "Colour")) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
                    val line = ink.cinnabar; val swatch = swatch(f.helpful)
                    Canvas(Modifier.size(22.dp)) { drawCircle(swatch); drawCircle(line, style = Stroke(1.dp.toPx())) }
                    Song(t(f.helpful.colorZh, f.helpful.colorEn))
                }
            }
            Fact(t("幸运数字", "Numbers"), f.helpful.numbers.joinToString("  "))
            Fact(t("财神方位", "Wealth"), say(l.dayPositionCaiDesc))
            Fact(t("贵人生肖", "Helpers"), f.helpers.joinToString(t("  ", ", "), transform = Zodiac::name))
            Fact(t("你的吉时", "Your hours"), if (f.bestHours.isEmpty()) t("今天没有特别合适的时辰", "No hour stands out today") else f.bestHours.joinToString("\n") { t("${it.zhi} ${it.range}", it.range) })
        }
    }
}

@Composable private fun FactRow(name: String, content: @Composable () -> Unit) = ColumnRow(name, if (isChinese) 68.dp else 88.dp, content = content)
@Composable private fun Fact(name: String, value: String) = FactRow(name) { Song(value, 17, Face.Regular) }

private fun swatch(e: Element) = when (e) {
    Element.Wood -> Color(0xFF2E8C66); Element.Fire -> Color(0xFFCC291F); Element.Earth -> Color(0xFFC28C33); Element.Metal -> Color(0xFFF7F7F2); Element.Water -> Color(0xFF1F212B)
}

/** Puts the middle of the content at a point of its parent, in pixels. */
fun Modifier.middleAt(x: Float, y: Float) = layout { content, _ ->
    val placed = content.measure(Constraints())
    layout(0, 0) { placed.place((x - placed.width / 2f).toInt(), (y - placed.height / 2f).toInt()) }
}

/** The twelve branches in a ring. Lines show which signs today's branch joins and which one it clashes with. */
@Composable
private fun ZodiacSheet(day: Day, mine: Int?) = Sheet {
    val branch = Zodiac.branches.indexOf(Almanac.of(day).lunar.dayZhi)
    val six = (0..11).first { Relation.of(branch, it) == Relation.SixHarmony }
    val three = (0..11).filter { Relation.of(branch, it) == Relation.ThreeHarmony }
    val clash = (branch + 6) % 12
    Song(t("今天是${Zodiac.branches[branch]}日，属${Zodiac.animals[branch]}", "Today is ${if (branch == 1) "an" else "a"} ${Zodiac.name(branch)} day"), 24, if (isChinese) Face.Brush else Face.Black)

    // A compass plate (罗盘): one field for each sign, and the relations of today inside the ring.
    BoxWithConstraints(Modifier.fillMaxWidth().aspectRatio(1f).clearAndSetSemantics {}) {
        val r = constraints.maxWidth / 2f
        val dp = r * 2 / maxWidth.value
        val inner = r - 66 * dp
        fun at(i: Float, radius: Float) = Offset(r + sin(i * PI.toFloat() / 6) * radius, r - cos(i * PI.toFloat() / 6) * radius)
        val black = ink.inkBlack; val green = ink.inkGreen; val blue = ink.inkBlue; val red = ink.inkRed
        Canvas(Modifier.fillMaxSize()) {
            val middle = Offset(r, r)
            drawPath(Path().apply {
                arcTo(Rect(middle, r - 5 * dp), branch * 30f - 105, 30f, true)
                arcTo(Rect(middle, inner + 4 * dp), branch * 30f - 75, -30f, false)
                close()
            }, black)
            for ((radius, width) in listOf(r - dp to 2f, r - 5 * dp to 0.6f, inner + 4 * dp to 0.6f, inner to 2f)) drawCircle(black, radius, middle, style = Stroke(width * dp))
            for (i in 0..11) drawLine(black, at(i + 0.5f, inner + 4 * dp), at(i + 0.5f, r - 5 * dp), 0.6f * dp)
            val dot = inner - 5 * dp
            fun join(a: Int, b: Int, color: Color, dash: PathEffect? = null) = drawLine(color, at(a.toFloat(), dot), at(b.toFloat(), dot), 2 * dp, pathEffect = dash)
            (listOf(branch) + three + branch).zipWithNext { a, b -> join(a, b, green) }
            join(branch, six, blue)
            join(branch, clash, red, PathEffect.dashPathEffect(floatArrayOf(6 * dp, 4 * dp)))
            for ((i, color) in three.map { it to green } + (six to blue) + (clash to red) + (branch to black)) drawCircle(color, 4.5f * dp, at(i.toFloat(), dot))
        }
        for (i in 0..11) {
            val color = when (i) { branch -> ink.paper; clash -> red; six -> blue; in three -> green; else -> ink.inkSoft }
            val mark = if (i == branch) ink.straw else red
            val p = at(i.toFloat(), r - 33 * dp)
            Column(Modifier.middleAt(p.x, p.y).size(62.dp).drawBehind { if (i == mine) brushCircle(mark, inset = 1.dp) }, Arrangement.Center, Alignment.CenterHorizontally) {
                Song(Zodiac.name(i), if (isChinese) 25 else 14, if (isChinese) Face.Brush else Face.Bold, color = color, printed = true, lines = 1)
                if (isChinese) Song(Zodiac.branches[i], 13, Face.Regular, color = color, printed = true, lines = 1)
            }
        }
    }
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Key(t("六合", "Six Harmony"), listOf(six), ink.inkBlue)
        Key(t("三合", "Three Harmony"), three, ink.inkGreen)
        Key(t("相冲", "Clash"), listOf(clash), ink.inkRed)
    }
    if (mine != null) Note(t("红圈是你的生肖。", "The red circle marks your sign."))
}

@Composable
private fun Key(name: String, signs: List<Int>, color: Color) = Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, Arrangement.spacedBy(12.dp)) {
    Song(name, 17, Face.Regular, Modifier.weight(1f).alignByBaseline(), color)
    Song(signs.joinToString(t("  ", ", "), transform = Zodiac::name), 17, modifier = Modifier.alignByBaseline(), color = color)
}
