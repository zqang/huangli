package com.zqang.huangli.model

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.content.edit
import com.nlf.calendar.EightChar
import com.nlf.calendar.Solar

/** What the user told the app. It stays in the app's own storage on this phone. */
class Store(context: Context) {
    private val saved: SharedPreferences = context.getSharedPreferences("huangli", Context.MODE_PRIVATE)

    init { if ("isChinese" in saved) isChinese = saved.getBoolean("isChinese", false) }
    /** The choice of the user, from now on. */
    var chinese: Boolean
        get() = isChinese
        set(value) { isChinese = value; saved.edit { putBoolean("isChinese", value) } }

    private var birthState by mutableStateOf(saved.getString("birth", null)?.let(Birth::read))
    var birth: Birth?
        get() = birthState
        set(value) { birthState = value; saved.edit { putString("birth", value?.write()) } }

    private var regionState by mutableStateOf(saved.getStringSet("regions", null)?.let { names -> Region.entries.filter { it.name in names }.toSet() } ?: Region.entries.toSet())
    var regions: Set<Region>
        get() = regionState
        set(value) { regionState = value; saved.edit { putStringSet("regions", value.map { it.name }.toSet()) } }

    private var lunarState by mutableStateOf(saved.getInt("lunarBirthdayMonth", 8) to saved.getInt("lunarBirthdayDay", 15))
    /** Month and day of the lunar birthday. */
    var lunarBirthday: Pair<Int, Int>
        get() = lunarState
        set(value) { lunarState = value; saved.edit { putInt("lunarBirthdayMonth", value.first); putInt("lunarBirthdayDay", value.second) } }
}

/** [hour] is null when the birth time is not known. */
data class Birth(val year: Int, val month: Int, val day: Int, val hour: Int? = null, val minute: Int = 0, val isMale: Boolean) {
    /** Clock time as entered. The app does not convert it to true solar time. */
    val chart: EightChar get() = Solar.fromYmdHms(year, month, day, hour ?: 12, minute, 0).lunar.eightChar

    /** The pillars. There is no hour pillar when the birth time is not known. */
    val pillars: List<String> get() = chart.let { c -> listOf(c.year, c.month, c.day) + if (hour == null) emptyList() else listOf(c.time) }

    val spokenPillars get() = pillars.map(::sayPillar).let { if (isChinese) listed(it) else it.joinToString() }

    /** Zodiac by 立春, to match the year pillar. */
    val zodiacIndex get() = Zodiac.branches.indexOf(chart.yearZhi)

    fun write() = listOf(year, month, day, hour ?: -1, minute, if (isMale) 1 else 0).joinToString(",")

    companion object {
        fun read(text: String): Birth? {
            val n = text.split(",").mapNotNull { it.toIntOrNull() }
            return if (n.size == 6) Birth(n[0], n[1], n[2], n[3].takeIf { it >= 0 }, n[4], n[5] == 1) else null
        }
    }
}
