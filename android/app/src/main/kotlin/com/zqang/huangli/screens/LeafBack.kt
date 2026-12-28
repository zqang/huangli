package com.zqang.huangli.screens

import androidx.compose.foundation.layout.width
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.ColumnRow
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.FrameWidth
import com.zqang.huangli.design.Inked
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.clearAndSetSemanticsLabel
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.pageFrame
import com.zqang.huangli.design.paper
import com.zqang.huangli.model.*

/** The small print: everything the front has no room for, in text that follows the user's text size. */
@Composable
fun LeafBack(day: Day, store: Store, turnBack: () -> Unit) = Inked(ink.inkBlack) {
    val a = Almanac.of(day); val l = a.lunar
    Box(Modifier.fillMaxSize().paper(ink.paperBack)) {
        Column(
            Modifier.fillMaxSize().padding(start = 11.dp, end = 11.dp, top = 18.dp, bottom = 12.dp).pageFrame(ink.rule).padding(FrameWidth).clipToBounds()
                .verticalScroll(rememberScrollState()).padding(horizontal = 12.dp, vertical = 14.dp),
            Arrangement.spacedBy(18.dp),
        ) {
            Column(Modifier.padding(end = 52.dp), Arrangement.spacedBy(4.dp)) {
                Song(a.lunarDate, if (isChinese) 28 else 23, if (isChinese) Face.Brush else Face.Black)
                for (note in notesOf(a, store.regions)) Song(note)
            }
            Terms(t("宜", "Good for"), a.yi)
            Terms(t("忌", "Avoid"), a.ji)

            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                val clash = say(l.dayChongShengXiao); val side = say(l.daySha).lowercase()
                Line(t("冲煞", "Clash"), t("冲$clash 煞$side", "$clash, $side"), t("生肖属${clash}的人今天多留心", "People born in the year of the $clash take care. The $side is the bad direction."))
                Line(t("值日", "Day officer"), t("${l.zhiXing}日", say(l.zhiXing)))
                Line(t("天神", "Day god"), t("${l.dayTianShen} ${l.dayTianShenType}", say(l.dayTianShen)), remark(if (a.isYellowDay) "Yellow Road, a lucky day" else "Black Road, an unlucky day"))
                Line(t("二十八宿", "Lunar mansion"), a.mansion)
                Line(t("纳音", "Na Yin"), say(l.dayNaYin))
                Line(t("喜神", "God of Joy"), say(l.dayPositionXiDesc))
                Line(t("财神", "God of Wealth"), say(l.dayPositionCaiDesc))
                Line(t("福神", "God of Fortune"), say(l.dayPositionFuDesc))
                Line(t("胎神", "Foetus god"), a.foetusPlace, remark("Expectant mothers leave this spot undisturbed."))
                Line(t("彭祖百忌", "Peng Zu's taboos"), say(l.pengZuGan))
                Line("", say(l.pengZuZhi))
                // The names of these stars have no English form.
                if (isChinese) { Line("吉神宜趋", l.dayJiShen.joinToString(" ")); Line("凶煞宜忌", l.dayXiongSha.joinToString(" ")) }
                Line(t("月相", "Moon"), a.moon)
                Line(t("物候", "Season sign"), say(l.wuHou))
                a.coldCount?.let { Line(t("数九", "Cold days"), it, remark("The count of nine times nine days after Winter Solstice")) }
                a.hotCount?.let { Line(t("三伏", "Dog days"), it, remark("The hottest days of summer")) }
            }

            Song(t("时辰", "Two-hour periods"), 22, Face.Brush)
            for (hour in a.hours) Row(Modifier.semantics(mergeDescendants = true) {}, Arrangement.spacedBy(12.dp)) {
                Song(sayPillar(hour.time.ganZhi), if (isChinese) 18 else 16, modifier = (if (isChinese) Modifier else Modifier.width(72.dp)).alignByBaseline())
                Column(Modifier.weight(1f).alignByBaseline(), Arrangement.spacedBy(2.dp)) {
                    val word = if (hour.isLucky) t("吉", "Lucky") else t("凶", "Unlucky")
                    Song("${hour.range}  $word", 16, if (hour.isLucky) Face.Bold else Face.Regular, color = if (hour.isLucky) ink.inkRed else ink.inkSoft)
                    Song("${t("宜", "Good for:")} ${plain(hour.time.yi)}", 16, Face.Regular)
                    Song("${t("忌", "Avoid:")} ${plain(hour.time.ji)}", 16, Face.Regular, color = ink.inkSoft)
                }
            }
        }
        TurnedCorner(Modifier.align(Alignment.TopEnd), turnBack)
    }
}

/** A remark that only an English reader needs. */
private fun remark(english: String) = if (isChinese) null else english

private fun plain(terms: List<String>): String {
    val real = terms.filter { it != "无" }
    return if (real.isEmpty()) t("无", "nothing") else if (isChinese) real.joinToString(" ") else real.joinToString(", ") { say(it).lowercase() }
}

@Composable
private fun Terms(title: String, terms: List<String>) = Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
    Song(title, 22, Face.Brush)
    BoxWithConstraints {
        val columns = (maxWidth / ((if (isChinese) 72 else 130).dp * LocalDensity.current.fontScale)).toInt().coerceAtLeast(1)
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            for (row in terms.orNothing().chunked(columns)) Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (term in row) Box(Modifier.weight(1f).semantics(mergeDescendants = true) {}) { Song(say(term)) }
                repeat(columns - row.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

@Composable
private fun Line(name: String, value: String, note: String? = null) = ColumnRow(name, if (isChinese) 72.dp else 104.dp, color = ink.inkSoft) {
    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) { Song(value); note?.let { Note(it) } }
}

/** The corner of the leaf is folded over and shows a piece of its front. A tap turns the whole leaf. */
@Composable
private fun TurnedCorner(modifier: Modifier, action: () -> Unit) = Press(action, modifier.size(76.dp).clearAndSetSemanticsLabel(t("翻回正面", "Turn to the front"), action)) {
    val paper = ink.paper
    Canvas(Modifier.fillMaxSize()) {
        val s = size.width
        drawPath(Path().apply { lineTo(s, 0f); lineTo(s, s); close() }, paper)
        val fold = Path().apply { lineTo(s, s); lineTo(0f, s); close() }
        for (i in 1..4) translate(-0.6f * i.dp.toPx(), i.dp.toPx()) { drawPath(fold, Color.Black.copy(alpha = 0.07f)) }
        drawPath(fold, Brush.linearGradient(0.35f to lerp(paper, Color.White, 0.12f), 0.5f to lerp(paper, Color.Black, 0.18f), start = Offset(0f, s), end = Offset(s, 0f)))
    }
    Box(Modifier.offset(26.dp - 38.dp, 50.dp - 38.dp).size(76.dp).graphicsLayer { rotationZ = 45f }, Alignment.Center) { Song(t("正面", "Front"), 15, color = ink.inkRed, printed = true, lines = 1) }
}
