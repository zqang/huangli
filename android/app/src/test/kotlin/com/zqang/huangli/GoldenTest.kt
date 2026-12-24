package com.zqang.huangli

import com.zqang.huangli.model.*
import com.zqang.huangli.screens.setColumns
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.zip.GZIPInputStream

/** The iPhone app wrote the golden files (`Tools/golden`). This app must say the same thing about the same days. */
class GoldenTest {
    private val before = isChinese
    @After fun restore() { isChinese = before }

    @Test fun englishIsTheSameAsOnTheIPhone() = compare("en")
    @Test fun chineseIsTheSameAsOnTheIPhone() = compare("zh")

    private fun compare(name: String) {
        isChinese = name == "zh"
        val golden = GZIPInputStream(javaClass.getResourceAsStream("/golden-$name.txt.gz")!!).bufferedReader().readLines()
        val ours = lines()
        // lunar-java 1.7.9 words the place of the foetus god (胎神) in a newer way than LunarSwift 1.2.0. All else must be equal.
        fun String.withoutFoetusGod() = when { startsWith("back|") -> split("|").filterIndexed { i, _ -> i != 15 }; startsWith("foetus|") -> emptyList(); else -> listOf(this) }
        val wrong = golden.zip(ours).filter { it.first.withoutFoetusGod() != it.second.withoutFoetusGod() }
        assertTrue("${wrong.size} different lines, first:\n${wrong.take(4).joinToString("\n") { "iPhone  ${it.first}\nAndroid ${it.second}" }}", wrong.isEmpty())
        assertEquals(golden.size, ours.size)
    }

    private fun lines() = buildList {
        fun row(vararg parts: Any?) = add(parts.joinToString("|") { if (it is List<*>) it.joinToString(" ") else it.toString() })
        val days = (Day.first.jdn..Day.last.jdn step 37) + (Day(2026, 12, 1).jdn..Day(2028, 1, 31).jdn)
        for (jdn in days) {
            val day = Day(jdn); val a = Almanac.of(day); val l = a.lunar
            row("day", "${day.year}-${day.month}-${day.day}", day.weekday, a.lunarDate, l.dayInChinese, a.ganZhiYear, a.ganZhiMonth, a.ganZhiDay, a.zodiac, a.gridLabel, a.gridLabelIsSpecial,
                a.season, a.term.orEmpty(), a.nextTerm, a.festivals, a.folkDays, a.yi, a.ji, a.isYellowDay, a.hours.map { "${it.time.ganZhi}${it.isLucky}${it.range}" }, a.luckyTimes, a.yearTitle.second)
            row("say", sayPillar(a.ganZhiYear), sayPillar(a.ganZhiDay), sayStem(l.dayGan), sayBranch(l.dayZhi), a.mansion, a.moon, a.coldCount.orEmpty(), a.hotCount.orEmpty(), a.yi.map(::say))
            row("foetus", a.foetusPlace)
            row("back", l.dayChongShengXiao, l.daySha, l.zhiXing, l.dayTianShen, l.dayTianShenType, l.gong, l.xiu, l.zheng, l.animal, l.xiuLuck, l.dayNaYin, l.dayPositionXiDesc, l.dayPositionCaiDesc,
                l.dayPositionFuDesc, l.dayPositionTai, l.pengZuGan, l.pengZuZhi, l.dayJiShen, l.dayXiongSha, l.yueXiang, l.wuHou, l.shuJiu?.toFullString().orEmpty(), l.fu?.toFullString().orEmpty())
            if (jdn % 10 == 0) for (h in a.hours) row("hour", h.time.yi, h.time.ji)
            for (h in Holiday.on(day, Region.entries.toSet())) row("holiday", h.region.name, h.name, h.region.label, h.region.mark, h.kind.name.lowercase(), h.tentative)
        }
        for (year in listOf(1901, 1950, 2026, 2027, 2028, 2099)) {
            for (term in Almanac.terms(year)) row("term", term.day.jdn, term.name, term.clock)
            for ((day, name) in Almanac.festivals(year)) row("festival", day.jdn, name)
        }
        for (birth in listOf(Birth(1995, 6, 15, isMale = true), Birth(1988, 2, 4, 23, 30, false), Birth(1960, 12, 31, 0, isMale = true), Birth(2001, 5, 23, 9, 5, false))) {
            assertEquals(birth, Birth.read(birth.write()))
            val c = birth.chart; val (strong, helpful) = Fortune.balance(c, birth.hour != null)
            row("birth", birth.pillars, birth.spokenPillars, birth.zodiacIndex, strong, helpful.en, c.yearShiShenGan, c.monthShiShenGan, c.timeShiShenGan, c.yearHideGan, c.dayHideGan, c.yearNaYin, c.timeNaYin)
            for (d in c.getYun(if (birth.isMale) 1 else 0).getDaYun(9).drop(1)) row("cycle", d.ganZhi, d.startYear, d.endYear, d.startAge)
            for (offset in 0..119) {
                val f = Fortune(birth, Day(2026, 12, 24) + offset)
                row("fortune", f.god, f.godEnglish, f.relation.zh, f.relation.en, f.relation.advice, f.overall, f.verdict.seal, f.headline, f.helpful.colorZh, f.helpful.colorEn,
                    f.helpful.numbers, f.helpers, f.bestHours.map { it.zhi })
                for (area in Fortune.Area.entries) row("area", area.zh, area.en, f.scores[area], f.grade(area).seal, f.advice(area))
            }
        }
    }

    /** The rollers must never give a date that does not exist or that is outside the range. */
    @Test fun rollersStayOnRealDates() {
        val first = Day(1901, 1, 1); val last = Day(2026, 12, 24)
        assertEquals(Day(2025, 2, 28), Day.nearest(2025, 2, 31, first, last))
        assertEquals(Day(2024, 2, 29), Day.nearest(2024, 2, 30, first, last))
        assertEquals(last, Day.nearest(2026, 12, 31, first, last))
    }

    /** The vertical columns keep every term, in order, and no column is deeper than the page. */
    @Test fun columnsKeepEveryTerm() {
        assertEquals(listOf(listOf("嫁娶", "祭祀"), listOf("余事勿取", "开光"), listOf("会亲友", "入宅")), setColumns(listOf("嫁娶", "祭祀", "余事勿取", "开光", "会亲友", "入宅"), 7.2f))
        assertEquals(listOf(listOf("嫁娶", "祭祀"), listOf("祈福")), setColumns(listOf("嫁娶", "祭祀", "祈福"), 7.2f, 2.1f))
    }
}
