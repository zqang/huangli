package com.zqang.huangli.model

import com.nlf.calendar.util.HolidayUtil

enum class Region(private val zh: String, private val en: String, private val markZh: String, private val markEn: String) {
    malaysia("马来西亚", "Malaysia", "马", "M"),
    singapore("新加坡", "Singapore", "新", "S"),
    china("中国大陆", "China mainland", "中", "C");

    val label get() = t(zh, en)
    /** One character, small enough for a month cell. */
    val mark get() = t(markZh, markEn)
}

data class Holiday(
    val region: Region, val day: Day, val zh: String, val en: String, val kind: Kind = Kind.Off,
    /** Set by moon sighting, or marked "subject to change" by the government. */
    val tentative: Boolean = false,
) {
    enum class Kind { Off, Replacement, Work }

    val name get() = t(zh, en)

    companion object {
        /** Years with a published official list. Update both tables here and in the iPhone app when a new list comes out. */
        val years = 2027..2027

        fun on(day: Day, regions: Set<Region>): List<Holiday> = Region.entries.filter { it in regions }.flatMap { region ->
            if (region == Region.china) china(day) else table[day].orEmpty().filter { it.region == region }
        }

        private fun china(day: Day): List<Holiday> {
            val h = HolidayUtil.getHoliday(day.year, day.month, day.day) ?: return emptyList()
            val zh = h.name.replace("元旦节", "元旦")
            return listOf(Holiday(Region.china, day, zh, chinaEnglish[zh] ?: zh, if (h.isWork) Kind.Work else Kind.Off))
        }

        private val chinaEnglish = mapOf(
            "元旦" to "New Year's Day", "春节" to "Spring Festival", "清明节" to "Qingming", "劳动节" to "Labour Day",
            "端午节" to "Dragon Boat Festival", "中秋节" to "Mid-Autumn Festival", "国庆节" to "National Day",
            "国庆中秋" to "National Day and Mid-Autumn",
        )

        /**
         * Federal holidays only. Source: Prime Minister's Department list, 27 August 2026 (FMM circular GI/15/2026).
         * A replacement day follows note 1 of that circular, for states that rest on Sunday.
         */
        val malaysia = listOf(
            my(2026, 12, 25, "圣诞节", "Christmas Day"),
            my(2027, 2, 6, "春节", "Chinese New Year"),
            my(2027, 2, 7, "春节初二", "Chinese New Year, day 2"),
            my(2027, 2, 8, "春节补假", "Chinese New Year, replacement", Kind.Replacement),
            my(2027, 3, 10, "开斋节", "Hari Raya Puasa", tentative = true),
            my(2027, 3, 11, "开斋节次日", "Hari Raya Puasa, day 2", tentative = true),
            my(2027, 5, 1, "劳动节", "Workers' Day"),
            my(2027, 5, 17, "哈芝节", "Hari Raya Qurban", tentative = true),
            my(2027, 5, 20, "卫塞节", "Wesak Day"),
            my(2027, 6, 6, "回历新年", "Awal Muharam"),
            my(2027, 6, 7, "国家元首诞辰", "Agong's Birthday"),
            my(2027, 6, 8, "回历新年补假", "Awal Muharam, replacement", Kind.Replacement),
            my(2027, 8, 15, "先知诞辰", "Prophet Muhammad's Birthday"),
            my(2027, 8, 16, "先知诞辰补假", "Prophet's Birthday, replacement", Kind.Replacement),
            my(2027, 8, 31, "国庆日", "National Day"),
            my(2027, 9, 16, "马来西亚日", "Malaysia Day"),
            my(2027, 10, 28, "屠妖节", "Deepavali", tentative = true),
            my(2027, 12, 25, "圣诞节", "Christmas Day"),
        )

        /** Source: Ministry of Manpower press release, 18 June 2026. */
        val singapore = listOf(
            sg(2026, 12, 25, "圣诞节", "Christmas Day"),
            sg(2027, 1, 1, "元旦", "New Year's Day"),
            sg(2027, 2, 6, "春节", "Chinese New Year"),
            sg(2027, 2, 7, "春节初二", "Chinese New Year, day 2"),
            sg(2027, 2, 8, "春节补假", "Chinese New Year, observed", Kind.Replacement),
            sg(2027, 3, 10, "开斋节", "Hari Raya Puasa"),
            sg(2027, 3, 26, "耶稣受难日", "Good Friday"),
            sg(2027, 5, 1, "劳动节", "Labour Day"),
            sg(2027, 5, 17, "哈芝节", "Hari Raya Haji"),
            sg(2027, 5, 20, "卫塞节", "Vesak Day"),
            sg(2027, 8, 9, "国庆日", "National Day"),
            sg(2027, 10, 28, "屠妖节", "Deepavali"),
            sg(2027, 12, 25, "圣诞节", "Christmas Day"),
        )

        private val table = (malaysia + singapore).groupBy { it.day }

        private fun my(y: Int, m: Int, d: Int, zh: String, en: String, kind: Kind = Kind.Off, tentative: Boolean = false) =
            Holiday(Region.malaysia, Day(y, m, d), zh, en, kind, tentative)
        private fun sg(y: Int, m: Int, d: Int, zh: String, en: String, kind: Kind = Kind.Off) = Holiday(Region.singapore, Day(y, m, d), zh, en, kind)
    }
}
