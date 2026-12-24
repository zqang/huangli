package com.zqang.huangli.model

import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.temporal.JulianFields
import java.util.Locale

/** A civil date with no time and no time zone, stored as its Julian day number. */
data class Day(val jdn: Int) : Comparable<Day> {
    constructor(date: LocalDate) : this(date.getLong(JulianFields.JULIAN_DAY).toInt())
    constructor(year: Int, month: Int, day: Int) : this(LocalDate.of(year, month, day))

    val date: LocalDate get() = LocalDate.MIN.with(JulianFields.JULIAN_DAY, jdn.toLong())
    val year get() = date.year
    val month get() = date.monthValue
    val day get() = date.dayOfMonth

    /** 0 is Sunday. */
    val weekday get() = (jdn + 1) % 7

    /** Text in the language of the app, not of the phone's region: `format("yyyy年M月", "MMMM yyyy")`. */
    fun format(zh: String, en: String): String = DateTimeFormatter.ofPattern(t(zh, en), if (isChinese) Locale.CHINA else Locale.ENGLISH).format(date)
    val spoken get() = format("yyyy年M月d日EEEE", "EEEE, d MMMM yyyy")
    val weekdayName get() = format("EEEE", "EEEE")
    val monthAndYear get() = format("yyyy年M月", "MMMM yyyy")
    val shortDate get() = format("M月d日", "d MMM")

    override fun compareTo(other: Day) = jdn - other.jdn
    operator fun plus(n: Int) = Day(jdn + n)
    operator fun minus(n: Int) = Day(jdn - n)
    operator fun minus(other: Day) = jdn - other.jdn

    companion object {
        /** The solar-term and holiday data is only sensible in this range. */
        val first = Day(1901, 1, 1)
        val last = Day(2099, 12, 31)
        val today get() = Day(LocalDate.now())

        /** The closest real date inside the range: the 31st becomes the 28th in February. */
        fun nearest(year: Int, month: Int, day: Int, first: Day, last: Day): Day {
            val start = LocalDate.of(year, month, 1)
            return Day(start.withDayOfMonth(day.coerceAtMost(start.lengthOfMonth()))).coerceIn(first, last)
        }
    }
}

/** A Gregorian month, numbered so that neighbours differ by one. */
data class Month(val index: Int) {
    constructor(day: Day) : this(day.year * 12 + day.month - 1)

    val year get() = index / 12
    val month get() = index % 12 + 1
    val firstDay get() = Day(year, month, 1)
    val length get() = firstDay.date.lengthOfMonth()
    val days get() = List(length) { firstDay + it }

    companion object {
        val first = Month(1901 * 12)
        const val COUNT = (2100 - 1901) * 12
    }
}
