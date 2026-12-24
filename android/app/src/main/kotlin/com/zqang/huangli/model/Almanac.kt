package com.zqang.huangli.model

import com.nlf.calendar.Lunar
import com.nlf.calendar.LunarTime
import com.nlf.calendar.Solar
import java.time.LocalTime
import kotlin.math.abs

/** One day's almanac. The lunar library keeps an unprotected cache, so every call stays on the main thread. */
class Almanac private constructor(val day: Day) {
    val lunar: Lunar = Solar.fromYmdHms(day.year, day.month, day.day, 12, 0, 0).lunar

    // 农历

    /** "十一月十六" or "Lunar month 11, day 16". The library writes 冬月 and 腊月; the number reads more clearly. */
    val lunarDate get() = t(monthName + lunar.dayInChinese, "$monthName, day ${lunar.day}")
    val monthName get() = monthName(lunar.month)

    // 节气 and festivals

    /** The solar term that starts on this day, or null. */
    val term: String? get() = lunar.jieQi.ifEmpty { null }

    /** 0 is spring. A season starts at 立春, 立夏, 立秋 or 立冬. */
    val season get() = (Zodiac.branches.indexOf(lunar.monthZhiExact) + 10) % 12 / 3

    /** Festivals that a wall calendar prints large. */
    val festivals: List<String> by lazy {
        buildList {
            addAll(lunar.festivals)
            if (lunar.month == 7 && lunar.day == 15) add("中元节")
            if (term == "清明") add("清明节")
            if (term == "冬至") add("冬至")
        }
    }

    /** Folk and temple days, for the small print. */
    val folkDays: List<String> by lazy { listOfNotNull(temple["${lunar.month}-${lunar.day}"]) + lunar.otherFestivals.filter { it != "中元节" } }

    /** Festivals, then the solar term, then folk days, each one once. */
    val allNames get() = festivals + listOfNotNull(term).filter { it !in festivals } + folkDays

    /** The one line under a date in the month grid. */
    val gridLabel get() = (festivals.firstOrNull() ?: term)?.let(::say)
        ?: if (lunar.day == 1) t(monthName, "Month ${abs(lunar.month)}") else t(lunar.dayInChinese, "${lunar.day}")
    val gridLabelIsSpecial get() = festivals.isNotEmpty() || term != null

    // 宜忌

    val yi: List<String> by lazy { lunar.dayYi.filter { it != "无" } }
    val ji: List<String> by lazy { lunar.dayJi.filter { it != "无" } }
    val isYellowDay get() = lunar.dayTianShenType == "黄道"

    // 时辰

    class Hour(val index: Int, val time: LunarTime) {
        val zhi: String get() = time.zhi
        val isLucky = time.tianShenLuck == "吉"
        /** 子 starts at 23:00 on the day before. */
        val range: String get() {
            val start = (index * 2 + 23) % 24
            return "$start:00–${(start + 2) % 24}:00"
        }
    }

    val hours: List<Hour> by lazy { lunar.times.take(12).mapIndexed(::Hour) }

    /** The lucky hours as times. Neighbours are one line: "23–3, 7–11". */
    val luckyTimes: String get() {
        val ranges = mutableListOf<IntArray>()
        for (hour in hours) if (hour.isLucky) { if (ranges.lastOrNull()?.get(1) == hour.index) ranges.last()[1]++ else ranges += intArrayOf(hour.index, hour.index + 1) }
        return ranges.joinToString { (from, to) -> "${(from * 2 + 23) % 24}–${(to * 2 + 23) % 24}" }
    }

    // The small print, in the language of the app

    val mansion get() = t("${lunar.gong}方${lunar.xiu}${lunar.zheng}${lunar.animal} ${lunar.xiuLuck}", "${mansions[lunar.xiu]}, ${if (lunar.xiuLuck == "吉") "lucky" else "unlucky"}")

    /** 胎神: the part of the home that people leave in peace during a pregnancy. */
    val foetusPlace: String get() {
        val parts = lunar.dayPositionTai.split(" ")
        if (isChinese || parts.size != 2) return lunar.dayPositionTai
        val names = foetusThings.filter { it.first in parts[0] }.map { it.second }.distinct()
        val side = parts[1].replace("房内", "").replace("外", "")
        return "${names.joinToString(" and ")}, ${if (parts[1].startsWith("外")) "outside" else "inside"}, ${if (side == "中") "centre" else say(side).lowercase()}"
    }

    /** 数九 and 三伏: the count of the coldest and of the hottest days. */
    val coldCount get() = lunar.shuJiu?.let { t(it.toFullString(), "Period ${"一二三四五六七八九".indexOf(it.name[0]) + 1} of 9, day ${it.index}") }
    val hotCount get() = lunar.fu?.let { t(it.toFullString(), "${mapOf("初伏" to "First", "中伏" to "Middle", "末伏" to "Last")[it.name]} period, day ${it.index}") }

    /** The plain name of the moon's shape, from the day of the lunar month. */
    val moon: String get() = if (isChinese) lunar.yueXiang else when (lunar.day) {
        1 -> "New moon"
        in 2..6 -> "Waxing crescent"
        in 7..8 -> "First quarter"
        in 9..14 -> "Waxing gibbous"
        in 15..16 -> "Full moon"
        in 17..21 -> "Waning gibbous"
        in 22..23 -> "Last quarter"
        else -> "Waning crescent"
    }

    // 干支: the year name and its animal both change at 春节 here, as a wall calendar prints them. The 八字 chart uses 立春 instead.

    val ganZhiYear: String get() = lunar.yearInGanZhi
    val ganZhiMonth: String get() = lunar.monthInGanZhi
    val ganZhiDay: String get() = lunar.dayInGanZhi
    val zodiac: String get() = lunar.yearShengXiao

    /** The title of the day and of the month, in Chinese and in English. */
    val yearTitle get() = "${ganZhiYear}年 $zodiac" to "${Glossary.english[zodiac]} Year"

    /** The days to the next solar term. */
    val nextTerm: String get() {
        val next = lunar.nextJieQi
        val days = next.solar.toDay() - day
        return t("再过${days}天${next.name}", "$days ${if (days == 1) "day" else "days"} to ${say(next.name)}")
    }

    class Term(val day: Day, val name: String, val clock: String)

    companion object {
        private val cache = HashMap<Day, Almanac>()

        fun of(day: Day): Almanac {
            if (cache.size > 1000) cache.clear() // ponytail: drop all, use an LRU if a scan ever thrashes it
            return cache.getOrPut(day) { Almanac(day) }
        }

        fun monthName(month: Int) = t((if (month < 0) "闰" else "") + listOf("正", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二")[abs(month) - 1] + "月",
            "${if (month < 0) "Leap" else "Lunar"} month ${abs(month)}")

        /** The 24 terms of one solar year in date order, with the clock time (UTC+8) at which each one starts. */
        fun terms(year: Int): List<Term> =
            // The table of a day in June holds every term from the December before to the March after.
            of(Day(year, 6, 15)).lunar.jieQiTable.values.filter { it.year == year }.map { at ->
                val day = at.toDay()
                Term(day, of(day).term.orEmpty(), "${at.hour}:${"%02d".format(at.minute)}")
            }.sortedBy { it.day }

        fun festivals(year: Int): List<Pair<Day, String>> =
            (Day(year, 1, 1).jdn..Day(year, 12, 31).jdn).flatMap { jdn -> of(Day(jdn)).festivals.map { Day(jdn) to it } }

        val currentHourIndex get() = (LocalTime.now().hour + 1) / 2 % 12

        private val mansions = mapOf(
            "角" to "Horn", "亢" to "Neck", "氐" to "Root", "房" to "Room", "心" to "Heart", "尾" to "Tail", "箕" to "Winnowing Basket",
            "斗" to "Dipper", "牛" to "Ox", "女" to "Girl", "虚" to "Emptiness", "危" to "Rooftop", "室" to "Encampment", "壁" to "Wall",
            "奎" to "Legs", "娄" to "Bond", "胃" to "Stomach", "昴" to "Hairy Head", "毕" to "Net", "觜" to "Turtle Beak", "参" to "Three Stars",
            "井" to "Well", "鬼" to "Ghost", "柳" to "Willow", "星" to "Star", "张" to "Extended Net", "翼" to "Wings", "轸" to "Chariot",
        )
        private val foetusThings = listOf(
            "门" to "door", "碓" to "mill", "磨" to "mill", "厨" to "stove", "灶" to "stove", "仓" to "storeroom", "床" to "bed", "厕" to "toilet", "炉" to "hearth", "栖" to "bird roost",
        )
        private val temple = mapOf(
            "1-5" to "迎财神", "1-9" to "天公诞", "2-19" to "观音诞", "3-23" to "妈祖诞", "4-8" to "浴佛节",
            "6-19" to "观音成道", "6-24" to "关帝诞", "9-1" to "九皇爷诞", "9-19" to "观音出家",
        )
    }
}

fun Solar.toDay() = Day(year, month, day)

object Zodiac {
    val animals = listOf("鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪")
    val branches = listOf("子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥")
    /** "马" or "Horse". */
    fun name(i: Int) = say(animals[i])
}
