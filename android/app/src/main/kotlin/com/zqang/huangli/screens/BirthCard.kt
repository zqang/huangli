package com.zqang.huangli.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.BelowRail
import com.zqang.huangli.design.Choice
import com.zqang.huangli.design.DateRollers
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.LabelButton
import com.zqang.huangli.design.NamedRoller
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Option
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.RedCard
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.StampToggle
import com.zqang.huangli.design.ink
import com.zqang.huangli.model.*

/**
 * 庚帖: the red card on which a family writes a person's year, month, day and hour of birth.
 * The four pillars under the rollers are the real chart, and they change as the rollers turn. [done] with null deletes the birth date.
 */
@Composable
fun BirthCard(existing: Birth?, today: Day, done: (Birth?) -> Unit) {
    var day by remember { mutableStateOf(existing?.let { Day(it.year, it.month, it.day) } ?: Day(1995, 6, 15)) }
    var knowsTime by remember { mutableStateOf(existing?.hour != null) }
    var hour by remember { mutableIntStateOf(existing?.hour ?: 12) }
    var minute by remember { mutableIntStateOf(existing?.minute ?: 0) }
    var isMale by remember { mutableStateOf(existing?.isMale ?: true) }
    val birth = Birth(day.year, day.month, day.day, hour.takeIf { knowsTime }, if (knowsTime) minute else 0, isMale)
    val chart = birth.chart

    RedCard(18.dp, BelowRail) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Column(Modifier.weight(1f), Arrangement.spacedBy(2.dp)) {
                Song(t("庚帖", "Birth card"), if (isChinese) 30 else 26, if (isChinese) Face.Brush else Face.Black)
                Song(t("写下生辰，就能看每天的运势。", "Set your birth date to read each day's fortune."), 16, Face.Regular)
            }
            val line = ink.straw
            Box(Modifier.size(if (isChinese) 56.dp else 72.dp).drawBehind {
                drawCircle(line, size.width / 2 - 1.dp.toPx(), style = Stroke(2.dp.toPx())); drawCircle(line, size.width / 2 - 4.3.dp.toPx(), style = Stroke(0.6.dp.toPx()))
            }, Alignment.Center) { Song(Zodiac.name(birth.zodiacIndex), if (isChinese) 34 else 15, if (isChinese) Face.Brush else Face.Black, printed = true, lines = 1) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(7.dp)) {
            DateRollers(day, { day = it }, last = today, under = listOf(chart.year, chart.month, chart.day))
            NamedRoller(t("时", "Hour"), 0..23, hour, { hour = it }, under = chart.time.takeIf { knowsTime }, isShut = !knowsTime)
            NamedRoller(t("分", "Min"), 0..59, minute, { minute = it }, isShut = !knowsTime) { "%02d".format(it) }
        }
        Song(t("农历${Almanac.of(day).lunarDate}", Almanac.of(day).lunarDate), 18)
        StampToggle(t("知道出生时间", "I know the birth time"), t("知", "Yes"), knowsTime, { knowsTime = it }, ink.straw, ink.redPaper)
        Choice(listOf(Option(true, "男", "Male"), Option(false, "女", "Female")), isMale, { isMale = it }, brush = ink.straw)
        LabelButton(if (existing == null) t("看今日运势", "See today's fortune") else t("保存", "Save")) { done(birth) }
        Note(t("传统八字用性别来看感情和排大运。资料只留在这台手机里。", "Traditional readings use sex for love and for the ten-year cycles. All of this stays on this phone."), color = ink.straw)
        if (existing != null) Press({ done(null) }, Modifier.heightIn(min = 48.dp), align = Alignment.CenterStart) { Song(t("删除生辰", "Delete birth date"), 16, Face.Regular, underline = true) }
    }
}
