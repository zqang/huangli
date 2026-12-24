import Foundation

/// A civil date with no time and no time zone, stored as its Julian day number.
nonisolated struct Day: Hashable, Comparable, Identifiable, Sendable {
    let jdn: Int
    var id: Int { jdn }

    /// The solar-term and holiday data is only sensible in this range.
    static let first = Day(1901, 1, 1)
    static let last = Day(2099, 12, 31)

    init(jdn: Int) { self.jdn = jdn }

    init(_ year: Int, _ month: Int, _ day: Int) {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        jdn = day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    /// Always Gregorian: the phone itself may use the Buddhist or Japanese calendar.
    init(_ date: Date) {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        self.init(c.year ?? 2000, c.month ?? 1, c.day ?? 1)
    }

    static var today: Day { Day(.now) }

    var ymd: (year: Int, month: Int, day: Int) {
        let a = jdn + 32044
        let b = (4 * a + 3) / 146097
        let c = a - 146097 * b / 4
        let d = (4 * c + 3) / 1461
        let e = c - 1461 * d / 4
        let m = (5 * e + 2) / 153
        return (100 * b + d - 4800 + m / 10, m + 3 - 12 * (m / 10), e - (153 * m + 2) / 5 + 1)
    }
    var year: Int { ymd.year }
    var month: Int { ymd.month }
    var day: Int { ymd.day }

    /// 0 is Sunday.
    var weekday: Int { (jdn + 1) % 7 }

    /// Noon, so that no daylight-saving change can move the date.
    var date: Date {
        let (y, m, d) = ymd
        return Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: 12)) ?? .now
    }

    @MainActor func text(_ format: Date.FormatStyle) -> String { date.formatted(format.locale(AppLanguage.shared.locale)) }
    @MainActor var spoken: String { text(.init(date: .complete, time: .omitted)) }

    /// The closest real date inside the range: the 31st becomes the 28th in February.
    static func nearest(_ year: Int, _ month: Int, _ day: Int, in range: ClosedRange<Day>) -> Day {
        let first = Day(year, month, 1), last = Month(first).days.last ?? first
        return min(max(min(first + (day - 1), last), range.lowerBound), range.upperBound)
    }

    static func < (a: Day, b: Day) -> Bool { a.jdn < b.jdn }
    static func + (a: Day, n: Int) -> Day { Day(jdn: a.jdn + n) }
    static func - (a: Day, b: Day) -> Int { a.jdn - b.jdn }
}

/// A Gregorian month, numbered so that neighbours differ by one.
nonisolated struct Month: Hashable, Identifiable, Sendable {
    let index: Int
    /// The month itself, because the month grid's scroll position is a `Month` and must match the page's id.
    var id: Self { self }
    init(index: Int) { self.index = index }
    init(_ day: Day) { let (y, m, _) = day.ymd; index = y * 12 + m - 1 }

    static let all = (1901 * 12..<2100 * 12).map(Month.init(index:))

    var year: Int { index / 12 }
    var month: Int { index % 12 + 1 }
    var firstDay: Day { Day(year, month, 1) }
    var days: [Day] {
        (firstDay.jdn..<Month(index: index + 1).firstDay.jdn).map(Day.init(jdn:))
    }
}
