@preconcurrency import LunarSwift
import SwiftUI

/// Where one lunar date falls in each of the next years, for lunar birthdays and death anniversaries.
struct ConvertScreen: View {
    let today: Day
    let open: (Day) -> Void
    @AppStorage("lunarBirthdayMonth") private var month = 8
    @AppStorage("lunarBirthdayDay") private var dayOfMonth = 15
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Match: Identifiable {
        let day: Day, isShort: Bool
        var id: Int { day.jdn }
    }

    private var matches: [Match] {
        (today.year - 1...today.year + 10).compactMap { year in
            guard let m = LunarMonth.fromYm(lunarYear: year, lunarMonth: month) else { return nil }
            let s = Lunar.fromYmdHms(lunarYear: year, lunarMonth: month, lunarDay: min(dayOfMonth, m.dayCount)).solar
            let day = Day(s.year, s.month, s.day)
            return day >= today ? Match(day: day, isShort: dayOfMonth > m.dayCount) : nil
        }
    }

    var body: some View {
        Board(zh: "农历生日", en: "Lunar birthday", back: .more) {
            VStack(alignment: .leading, spacing: 12) {
                Text(t("农历哪一天？", "Which lunar date?")).song(24, .brush, relativeTo: .title2)
                HStack(spacing: 10) {
                    Roller(name: t("农历月", "Lunar month"), values: 1...12, value: $month, font: .printed(25, .black), text: { t(Almanac.monthName($0), "Month \($0)") })
                    Roller(name: t("农历日", "Lunar day"), values: 1...30, value: $dayOfMonth, font: .printed(25, .black)) { t(LunarUtil.DAY[$0], "Day \($0)") }
                }
            }
            .redCard()
            .belowRail()

            let matches = matches
            let perRow = typeSize.isAccessibilitySize ? 1 : 3
            if let next = matches.first {
                NextLeaf(day: next.day, away: next.day - today, isShort: next.isShort, open: open)
            }
            ForEach(Array(stride(from: 1, to: matches.count, by: perRow)), id: \.self) { start in
                VStack(spacing: -2) {
                    Stitching(height: 12).zIndex(1)
                    HStack(spacing: 10) {
                        ForEach(matches[start..<min(start + perRow, matches.count)]) { match in
                            Button { open(match.day) } label: { SmallLeaf(day: match.day, isShort: match.isShort) }.buttonStyle(LeafPress())
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
            Text(t("遇到闰月，按第一个月算。有的农历月只有廿九，三十生日的人就在廿九过。", "In a leap month year, the first of the two months counts. Some lunar months have only 29 days, and then day 30 moves to day 29."))
                .note().foregroundStyle(Color.straw).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 8)
        }
    }
}

/// The next one, large, with the days that are left.
private struct NextLeaf: View {
    let day: Day
    let away: Int
    let isShort: Bool
    let open: (Day) -> Void
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let ink = inkColor(day, store.regions)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .center, spacing: 18))
        Button { open(day) } label: {
            layout {
                Text(verbatim: "\(day.day)").font(.numeral(92)).foregroundStyle(ink).fixedSize().frame(minWidth: 112)
                VStack(alignment: .leading, spacing: 3) {
                    Text(day.text(.dateTime.year().month(.wide))).song(20, .black).foregroundStyle(ink)
                    Text(day.text(.dateTime.weekday(.wide))).song(17, .regular)
                    PrintRule(ink: ink).padding(.vertical, 5)
                    Text(away == 0 ? t("就是今天", "Today") : t("还有\(away)天", "In \(away) days")).song(17, .black)
                    if isShort { Text(t("这个月只有廿九", "This lunar month has 29 days")).note().foregroundStyle(Color.inkSoft) }
                }
            }
            .sheet()
        }
        .buttonStyle(LeafPress())
        .accessibilityElement(children: .combine)
    }
}

/// One year of the lunar date as a small calendar leaf.
private struct SmallLeaf: View {
    let day: Day
    let isShort: Bool
    @Environment(Store.self) private var store

    var body: some View {
        let ink = inkColor(day, store.regions)
        VStack(spacing: 0) {
            Text(verbatim: "\(day.year)").font(.printed(15, .bold)).foregroundStyle(Color.paper)
                .frame(maxWidth: .infinity).frame(height: 24).background(ink)
            Text(verbatim: "\(day.day)").font(.numeral(46)).foregroundStyle(ink).frame(height: 54).padding(.top, 4)
            Text(day.text(.dateTime.month(.wide))).song(15).foregroundStyle(ink)
            Text(day.text(.dateTime.weekday(.wide))).note().foregroundStyle(Color.inkSoft)
            Text(isShort ? t("过廿九", "on day 29") : " ").font(.printed(12, .regular)).foregroundStyle(Color.inkRed)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .foregroundStyle(Color.inkBlack)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background {
            Rectangle().fill(Color.paper).liesOnBoard()
            Rectangle().paper(.paper)
        }
        .overlay { Rectangle().worn() }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.spoken + (isShort ? t("，过廿九", ", on day 29") : ""))
    }
}
