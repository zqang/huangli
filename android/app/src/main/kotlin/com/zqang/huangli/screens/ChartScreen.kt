package com.zqang.huangli.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.ColumnRow
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.MaxType
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.SlipButton
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.isLargeType
import com.zqang.huangli.model.*

private class Pillar(val name: String, val god: String, val stem: String, val branch: String, val hidden: List<String>, val naYin: String)

/** The slip that goes back to a main screen. */
@Composable
fun BackTo(screen: Screen, back: () -> Unit) = SlipButton(screen.zh, screen.en, pointsBack = true, spoken = t("返回${screen.zh}", "Back to ${screen.en}"), onClick = back)

/** 四柱八字 */
@Composable
fun ChartScreen(birth: Birth, back: () -> Unit) {
    val c = birth.chart
    val knowsHour = birth.hour != null
    val pillars = listOfNotNull(
        Pillar(t("年柱", "Year"), c.yearShiShenGan, c.yearGan, c.yearZhi, c.yearHideGan, c.yearNaYin),
        Pillar(t("月柱", "Month"), c.monthShiShenGan, c.monthGan, c.monthZhi, c.monthHideGan, c.monthNaYin),
        Pillar(t("日柱", "Day"), "日主", c.dayGan, c.dayZhi, c.dayHideGan, c.dayNaYin),
        if (knowsHour) Pillar(t("时柱", "Hour"), c.timeShiShenGan, c.timeGan, c.timeZhi, c.timeHideGan, c.timeNaYin) else null,
    )
    val me = Element.ofStem(c.dayGan)
    val (isStrong, helpful) = Fortune.balance(c, knowsHour)

    Board("我的八字", "Birth chart", { BackTo(Screen.Fortune, back) }) {
        Sheet {
            MaxType(1.5f) {
                Row {
                    for (p in pillars) Column(Modifier.weight(1f).semantics(mergeDescendants = true) {}, Arrangement.spacedBy(6.dp), Alignment.CenterHorizontally) {
                        Song(p.name, 16, Face.Regular)
                        Small(p.god)
                        Song(sayStem(p.stem).replace(" ", "\n"), if (isChinese) 44 else 20, if (isChinese) Face.Brush else Face.Black, color = inkOf(Element.ofStem(p.stem)), align = TextAlign.Center)
                        Song(sayBranch(p.branch), if (isChinese) 44 else 20, if (isChinese) Face.Brush else Face.Black, color = inkOf(Element.ofBranch(p.branch)))
                        Small(p.naYin)
                        Song(if (isChinese) p.hidden.joinToString(" ") else p.hidden.joinToString("\n") { Element.ofStem(it).en }, 15, Face.Regular, align = TextAlign.Center)
                    }
                }
            }
        }
        Sheet(12.dp) {
            Song(t("五行", "Five elements"), 22, Face.Brush)
            for (e in Element.entries) ColumnRow(t(e.zh, e.en), if (isChinese) 28.dp else 64.dp, 17, Face.Bold) {
                // The characters of the chart that belong to this element.
                val mine = pillars.map { it.stem }.filter { Element.ofStem(it) == e }.map(::sayStem) + pillars.map { it.branch }.filter { Element.ofBranch(it) == e }.map(::sayBranch)
                Row { Song(mine.joinToString(t(" ", ", ")), if (isChinese) 24 else 17, Face.Black, Modifier.weight(1f).alignByBaseline(), inkOf(e)); Song("${mine.size}", modifier = Modifier.alignByBaseline()) }
            }
            Song(t("日主${c.dayGan}${me.zh}，${if (isStrong) "偏旺" else "偏弱"}，喜${helpful.zh}。这是只看字数和月令的简易判断。",
                "Your day master is ${sayStem(c.dayGan)}, on the ${if (isStrong) "strong" else "weak"} side. ${helpful.en} helps you. This is a simple reading from the count of the elements and the birth month."), 17, Face.Regular)
        }
        Sheet(12.dp) {
            Song(t("大运", "Ten-year cycles"), 22, Face.Brush)
            val thisYear = Day.today.year
            for (cycle in c.getYun(if (birth.isMale) 1 else 0).getDaYun(9).drop(1)) {
                val isNow = thisYear in cycle.startYear..cycle.endYear
                val color = if (isNow) ink.inkRed else ink.inkBlack
                Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}) {
                    Song(sayPillar(cycle.ganZhi), 20, if (isNow) Face.Black else Face.Regular, Modifier.weight(1f).alignByBaseline(), color)
                    val years = "${cycle.startYear}–${cycle.endYear}"; val age = t("${cycle.startAge}岁起", "from age ${cycle.startAge}")
                    if (isLargeType) Column(horizontalAlignment = Alignment.End) { Song(years, 17, Face.Regular, color = color); Song(age, 17, Face.Regular, color = color) }
                    else { Song(years, 17, Face.Regular, Modifier.alignByBaseline(), color); Song(age, 17, Face.Regular, Modifier.widthIn(min = 112.dp).alignByBaseline(), color, TextAlign.End) }
                }
            }
            Note(t("年龄是虚岁。出生时间按钟表时间，没有换算真太阳时；马来西亚和新加坡的真太阳时大约晚一小时，时柱可能因此不同。",
                "Ages use the Chinese count, where birth is one. The app uses clock time, not true solar time. In Malaysia and Singapore true solar time is about one hour behind, so the hour pillar can differ."))
        }
    }
}

@Composable
private fun Small(term: String) = Song(say(term), if (isChinese) 15 else 14, if (isChinese) Face.Bold else Face.Regular, align = TextAlign.Center)

@Composable
private fun inkOf(e: Element) = when (e) { Element.Wood -> ink.inkGreen; Element.Fire -> ink.inkRed; Element.Earth -> ink.inkEarth; Element.Metal -> ink.inkSoft; Element.Water -> ink.inkBlue }
