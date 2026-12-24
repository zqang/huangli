import Foundation
import LunarSwift

/// One day's almanac. LunarSwift keeps an unprotected cache, so every call stays on the main actor.
final class Almanac {
    let day: Day
    let lunar: Lunar

    private static var cache: [Day: Almanac] = [:]

    static func of(_ day: Day) -> Almanac {
        if let hit = cache[day] { return hit }
        if cache.count > 1000 { cache.removeAll() }  // ponytail: drop all, use an LRU if a scan ever thrashes it
        let new = Almanac(day)
        cache[day] = new
        return new
    }

    private init(_ day: Day) {
        self.day = day
        let (y, m, d) = day.ymd
        lunar = Solar.fromYmdHms(year: y, month: m, day: d, hour: 12).lunar
    }

    // MARK: 农历

    /// "十一月十六" or "Lunar month 11, day 16". LunarSwift writes 冬月 and 腊月; the number reads more clearly.
    var lunarDate: String { t("\(monthName)\(lunar.dayInChinese)", "\(monthName), day \(lunar.day)") }
    var monthName: String { Self.monthName(lunar.month) }

    static func monthName(_ month: Int) -> String {
        let names = ["正", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二"]
        return t((month < 0 ? "闰" : "") + names[abs(month) - 1] + "月", "\(month < 0 ? "Leap" : "Lunar") month \(abs(month))")
    }

    // MARK: 节气 and festivals

    /// The solar term that starts on this day, or nil.
    var term: String? { lunar.jieQi.isEmpty ? nil : lunar.jieQi }

    /// The 24 terms of one solar year in date order, with the clock time (UTC+8) at which each one starts.
    static func terms(in year: Int) -> [(day: Day, name: String, clock: String)] {
        // The table of a day in June holds every term from the December before to the March after.
        of(Day(year, 6, 15)).lunar.jieQiTable.values.filter { $0.year == year }.map { at in
            let day = Day(at.year, at.month, at.day)
            return (day, of(day).term ?? "", "\(at.hour):\(at.minute < 10 ? "0" : "")\(at.minute)")
        }
        .sorted { $0.day < $1.day }
    }

    static func festivals(in year: Int) -> [(day: Day, name: String)] {
        (Day(year, 1, 1).jdn...Day(year, 12, 31).jdn).map(Day.init(jdn:)).flatMap { day in of(day).festivals.map { (day, $0) } }
    }

    /// 0 is spring. A season starts at 立春, 立夏, 立秋 or 立冬.
    var season: Int { ((Zodiac.branches.firstIndex(of: lunar.monthZhiExact) ?? 0) + 10) % 12 / 3 }

    /// Festivals that a wall calendar prints large.
    lazy var festivals: [String] = {
        var all = lunar.festivals
        if lunar.month == 7, lunar.day == 15 { all.append("中元节") }
        if let term, ["清明", "冬至"].contains(term) { all.append(term == "清明" ? "清明节" : "冬至") }
        return all
    }()

    /// Folk and temple days, for the small print.
    lazy var folkDays: [String] = {
        let temple = ["1-5": "迎财神", "1-9": "天公诞", "2-19": "观音诞", "3-23": "妈祖诞", "4-8": "浴佛节",
                      "6-19": "观音成道", "6-24": "关帝诞", "9-1": "九皇爷诞", "9-19": "观音出家"]
        let own = temple["\(lunar.month)-\(lunar.day)"].map { [$0] } ?? []
        return own + lunar.otherFestivals.filter { $0 != "中元节" }
    }()

    /// The one line under a date in the month grid.
    var gridLabel: String {
        (festivals.first ?? term).map(say) ?? (lunar.day == 1 ? t(monthName, "Month \(abs(lunar.month))") : t(lunar.dayInChinese, "\(lunar.day)"))
    }
    var gridLabelIsSpecial: Bool { !festivals.isEmpty || term != nil }

    // MARK: 宜忌

    lazy var yi: [String] = lunar.dayYi.filter { $0 != "无" }
    lazy var ji: [String] = lunar.dayJi.filter { $0 != "无" }
    var isYellowDay: Bool { lunar.dayTianShenType == "黄道" }

    // MARK: 时辰

    struct Hour: Identifiable {
        let index: Int
        let time: LunarTime
        var id: Int { index }
        var zhi: String { time.zhi }
        var isLucky: Bool { time.tianShenLuck == "吉" }
        /// 子 starts at 23:00 on the day before.
        var range: String {
            let start = (index * 2 + 23) % 24
            return "\(start):00–\((start + 2) % 24):00"
        }
    }

    /// The lucky hours as times. Neighbours are one line: "23–3, 7–11".
    var luckyTimes: String {
        var ranges: [(from: Int, to: Int)] = []
        for hour in hours where hour.isLucky {
            if let last = ranges.last, last.to == hour.index { ranges[ranges.count - 1].to += 1 } else { ranges.append((hour.index, hour.index + 1)) }
        }
        return ranges.map { "\(($0.from * 2 + 23) % 24)–\(($0.to * 2 + 23) % 24)" }.joined(separator: ", ")
    }

    lazy var hours: [Hour] = lunar.times.prefix(12).enumerated().map { Hour(index: $0.offset, time: $0.element) }

    static var currentHourIndex: Int {
        (Calendar(identifier: .gregorian).component(.hour, from: .now) + 1) / 2 % 12
    }

    // MARK: The small print, in the language of the app

    var mansion: String {
        let names = ["角": "Horn", "亢": "Neck", "氐": "Root", "房": "Room", "心": "Heart", "尾": "Tail", "箕": "Winnowing Basket", "斗": "Dipper", "牛": "Ox", "女": "Girl",
                     "虚": "Emptiness", "危": "Rooftop", "室": "Encampment", "壁": "Wall", "奎": "Legs", "娄": "Bond", "胃": "Stomach", "昴": "Hairy Head", "毕": "Net", "觜": "Turtle Beak",
                     "参": "Three Stars", "井": "Well", "鬼": "Ghost", "柳": "Willow", "星": "Star", "张": "Extended Net", "翼": "Wings", "轸": "Chariot"]
        return t("\(lunar.gong)方\(lunar.xiu)\(lunar.zheng)\(lunar.animal) \(lunar.xiuLuck)", "\(names[lunar.xiu] ?? ""), \(lunar.xiuLuck == "吉" ? "lucky" : "unlucky")")
    }

    /// 胎神: the part of the home that people leave in peace during a pregnancy.
    var foetusPlace: String {
        let parts = lunar.dayPositionTai.split(separator: " ").map(String.init)
        guard !isChinese, parts.count == 2 else { return lunar.dayPositionTai }
        let things = [("门", "door"), ("碓", "mill"), ("磨", "mill"), ("厨", "stove"), ("灶", "stove"), ("仓", "storeroom"), ("床", "bed"), ("厕", "toilet"), ("炉", "hearth"), ("栖", "bird roost")]
        var names: [String] = []
        for (sign, name) in things where parts[0].contains(sign) && !names.contains(name) { names.append(name) }
        let side = parts[1].replacing("房内", with: "").replacing("外", with: "")
        return "\(names.joined(separator: " and ")), \(parts[1].hasPrefix("外") ? "outside" : "inside"), \(side == "中" ? "centre" : say(side).lowercased())"
    }

    /// 数九 and 三伏: the count of the coldest and of the hottest days.
    var coldCount: String? {
        lunar.shuJiu.map { t($0.fullString, "Period \(("一二三四五六七八九".firstOffset(of: String($0.name.prefix(1))) ?? 0) + 1) of 9, day \($0.index)") }
    }
    var hotCount: String? {
        lunar.fu.map { t($0.fullString, "\(["初伏": "First", "中伏": "Middle", "末伏": "Last"][$0.name] ?? "") period, day \($0.index)") }
    }

    /// The plain name of the moon's shape, from the day of the lunar month.
    var moon: String {
        if isChinese { return lunar.yueXiang }
        return moonEnglish
    }
    private var moonEnglish: String {
        switch lunar.day {
        case 1: "New moon"
        case ...6: "Waxing crescent"
        case ...8: "First quarter"
        case ...14: "Waxing gibbous"
        case ...16: "Full moon"
        case ...21: "Waning gibbous"
        case ...23: "Last quarter"
        default: "Waning crescent"
        }
    }

    // MARK: 干支

    /// The year name and its animal both change at 春节 here, as a wall calendar prints them.
    /// The 八字 chart uses 立春 instead.
    var ganZhi: (year: String, month: String, day: String) {
        (lunar.yearInGanZhi, lunar.monthInGanZhi, lunar.dayInGanZhi)
    }
    var zodiac: String { lunar.yearShengXiao }
    /// The title of the day and of the month.
    var yearTitle: (zh: String, en: String) { ("\(ganZhi.year)年 \(zodiac)", "\(Glossary.english[zodiac] ?? "") Year") }

    /// The days to the next solar term.
    var nextTerm: String {
        let next = lunar.nextJieQi, s = next.solar
        let days = Day(s.year, s.month, s.day) - day
        return t("再过\(days)天\(next.name)", "\(days) \(days == 1 ? "day" : "days") to \(say(next.name))")
    }
}

enum Zodiac {
    static let animals = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]
    static let branches = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]
    static let emoji = ["🐀", "🐂", "🐅", "🐇", "🐉", "🐍", "🐎", "🐐", "🐒", "🐓", "🐕", "🐖"]
}
