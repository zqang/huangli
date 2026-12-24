import SwiftUI

/// The printed side of one day, set as a page of an old 黄历: the lunar day is the large one, and thin lines divide the page.
struct LeafFront: View {
    let day: Day
    @Environment(Store.self) private var store

    var body: some View {
        let almanac = Almanac.of(day)
        let holidays = Holiday.on(day, in: store.regions)
        let ink = inkColor(day, store.regions)
        GeometryReader { g in
            let tall = g.size.height
            VStack(spacing: 0) {
                SolarLine(almanac: almanac, holidays: holidays, ink: ink).frame(height: 64)
                ThinRule()
                Group { if isChinese { LunarDay(almanac: almanac, ink: ink) } else { EnglishLunarDay(almanac: almanac, ink: ink) } }
                    .frame(height: min(tall * 0.40, tall - 313))  // a short page keeps room for the terms
                PrintRule()
                HStack(spacing: 0) {
                    // Chinese reads from the right, so 宜 is on the right.
                    if isChinese {
                        TermColumns(mark: .ji, terms: almanac.ji)
                        ThinRule(isUpright: true)
                        TermColumns(mark: .yi, terms: almanac.yi)
                    } else {
                        TermList(mark: .yi, terms: almanac.yi)
                        ThinRule(isUpright: true)
                        TermList(mark: .ji, terms: almanac.ji)
                    }
                }
                .frame(maxHeight: .infinity)
                PrintRule()
                Group { if isChinese { HourTable(hours: almanac.hours, isToday: day == .today) } else { LuckyHours(almanac: almanac, isToday: day == .today) } }
                    .frame(height: 50)
                ThinRule()
                LeafFooter(almanac: almanac)
            }
            .padding(PageFrame.width)
        }
        .background(PageFrame())
        .padding(.horizontal, 11)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .foregroundStyle(Color.inkBlack)
        .background { Rectangle().paper(.paper) }
    }
}

/// The solar date, and what the day is.
private struct SolarLine: View {
    let almanac: Almanac
    let holidays: [Holiday]
    let ink: Color

    private var notes: [String] {
        var all = (almanac.festivals + [almanac.term].compactMap { $0 }.filter { !almanac.festivals.contains($0) } + almanac.folkDays)
            .map(say)
        for (name, group) in Dictionary(grouping: holidays, by: \.name).sorted(by: { $0.key < $1.key }) {
            let places = list(group.map(\.region.name))
            all.append(group[0].kind == .work ? t("\(places)调休上班", "Work day in \(places)") : t("\(places)：\(name)", "\(name), \(places)"))
        }
        return all.isEmpty ? [almanac.nextTerm] : all
    }

    var body: some View {
        let day = almanac.day
        HStack(spacing: 11) {
            Text(verbatim: "\(day.day)").font(.numeral(46)).foregroundStyle(ink).fixedSize()
            VStack(alignment: .leading, spacing: 0) {
                Text(day.text(.dateTime.year().month(.wide))).font(.printed(17, .black))
                Text(day.text(.dateTime.weekday(.wide))).font(.printed(16, .regular))
            }
            .foregroundStyle(ink)
            .fixedSize()
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 1) {
                ForEach(notes.prefix(3), id: \.self) { Text($0).lineLimit(notes.count == 1 ? 3 : 1).minimumScaleFactor(0.65) }
            }
            .multilineTextAlignment(.trailing)
            .font(.printed(14))
        }
        .padding(.horizontal, 12)
    }
}

/// The lunar day in the largest print of the page. The month is on its right, and the 干支 of year, month and day are on its left.
private struct LunarDay: View {
    let almanac: Almanac
    let ink: Color

    var body: some View {
        GeometryReader { g in
            let small = min(17, g.size.height / 12)
            let large = min(g.size.width * 0.36, (g.size.height - 10) / 1.9)
            HStack(spacing: 0) {
                VStack(spacing: small * 0.7) {
                    Vertical("\(almanac.ganZhi.year)年", size: small)
                    Vertical("\(almanac.ganZhi.month)月", size: small)
                    Vertical("\(almanac.ganZhi.day)日", size: small)
                }
                .frame(width: 46)
                .frame(maxHeight: .infinity)
                ThinRule(isUpright: true)
                VStack(spacing: 0) {
                    ForEach(Array(almanac.lunar.dayInChinese).enumerated(), id: \.offset) {
                        Text(String($0.element)).font(.printed(large, .brush)).fixedSize().frame(height: large * 0.94)
                    }
                }
                .foregroundStyle(ink)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(almanac.lunarDate)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                ThinRule(isUpright: true)
                Vertical(almanac.monthName, size: min(33, g.size.height / 5.6), .brush)
                    .foregroundStyle(ink)
                    .padding(.top, 14)
                    .frame(width: 56)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// The same facts for an English page: the number of the lunar day, and below it the year, month and day by element and animal.
private struct EnglishLunarDay: View {
    let almanac: Almanac
    let ink: Color

    var body: some View {
        GeometryReader { g in
            let isShort = g.size.height < 170  // then the month stands beside the number
            let large = isShort ? g.size.height - 54 : min(g.size.width * 0.46, (g.size.height - 96) * 1.05)
            VStack(spacing: 0) {
                (isShort ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 0))) {
                    Text(almanac.monthName).font(.printed(18, .regular))
                    Text(verbatim: "\(almanac.lunar.day)").font(.numeral(large)).fixedSize().frame(height: large)
                }
                .foregroundStyle(ink)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(almanac.lunarDate)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                ThinRule()
                HStack(spacing: 0) {
                    pillar("Year", almanac.ganZhi.year)
                    ThinRule(isUpright: true)
                    pillar("Month", almanac.ganZhi.month)
                    ThinRule(isUpright: true)
                    pillar("Day", almanac.ganZhi.day)
                }
                .frame(height: 48)
            }
        }
    }

    private func pillar(_ name: String, _ pair: String) -> some View {
        VStack(spacing: 0) {
            Text(name).font(.printed(12, .regular)).foregroundStyle(Color.inkSoft)
            Text(sayPillar(pair)).font(.printed(15))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// 宜 or 忌, cut white into a small block. It stands at the head of its list.
private enum Mark {
    case yi, ji
    var word: some View {
        Text(self == .yi ? t("宜", "Good for") : t("忌", "Avoid")).font(isChinese ? .printed(21, .brush) : .printed(17, .black))
            .fixedSize()
            .padding(.horizontal, isChinese ? 0 : 10)
            .foregroundStyle(self == .yi ? Color.sealText : .paper)
            .frame(width: isChinese ? Self.side : nil, height: Self.side)
            .background(self == .yi ? Color.sealRed : .inkBlack)
    }
    static let side = 30.0
}

private struct TermList: View {
    let mark: Mark
    let terms: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            mark.word
            ViewThatFits(in: .vertical) {
                ForEach([10, 9, 8, 7, 6, 5, 4, 3, 2, 1], id: \.self, content: rows)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding([.horizontal, .top], 12)
    }

    private func rows(_ limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(terms.prefix(limit), id: \.self) { term in
                Text(say(term)).font(.printed(16)).lineLimit(1).minimumScaleFactor(0.6).frame(height: 25)
            }
            if terms.count > limit {
                Text("+\(terms.count - limit) on the back").font(.printed(13, .regular)).foregroundStyle(Color.inkSoft).frame(height: 24)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Terms in columns from top to bottom, and the columns from right to left, with a line between two columns.
struct TermColumns: View {
    fileprivate let mark: Mark
    let terms: [String]
    private static let pitch = 27.0, line = 19.0, gap = 0.5

    /// Fills each column until the next term does not fit. `depth` is the height of a column in characters, and `head` is what the mark takes from the first one.
    static func set(_ terms: [String], depth: Double, head: Double = 0) -> [[String]] {
        terms.reduce(into: []) { columns, term in
            let used = columns.last.map { $0.reduce(columns.count == 1 ? head : 0) { $0 + Double($1.count) + gap } } ?? .infinity
            if used + Double(term.count) <= depth { columns[columns.count - 1].append(term) } else { columns.append([term]) }
        }
    }

    var body: some View {
        GeometryReader { g in
            let all = Self.set(terms, depth: (g.size.height - 20) / Self.line, head: Mark.side / Self.line + Self.gap)
            let room = max(1, Int((g.size.width - 12) / Self.pitch))
            // The last column says how many terms are only on the back.
            let shown = all.count <= room ? all : Array(all.prefix(room - 1))
            let left = terms.count - shown.joined().count
            HStack(alignment: .top, spacing: 0) {
                Spacer(minLength: 0)
                if left > 0 { Vertical("背面\(left)项", size: 13, .regular).foregroundStyle(Color.inkSoft).frame(width: Self.pitch) }
                ForEach(Array(shown.enumerated()).reversed(), id: \.offset) { i, column in
                    ThinRule(isUpright: true).opacity(0.55).padding(.vertical, -10)
                    VStack(spacing: Self.line * Self.gap) {
                        if i == 0 { mark.word }
                        ForEach(column, id: \.self) { Vertical($0, size: Self.line / 1.1) }
                    }
                    .frame(width: Self.pitch - 0.6 + (i == 0 ? 12 : 0))
                }
            }
            .padding(.vertical, 10)
            .frame(height: g.size.height, alignment: .top)
        }
    }
}

/// The twelve two-hour periods. The one of now is cut white into a block.
private struct HourTable: View {
    let hours: [Almanac.Hour]
    let isToday: Bool

    var body: some View {
        HStack(spacing: 0) {
            ForEach(hours) { hour in
                let isNow = isToday && hour.index == Almanac.currentHourIndex, now = hour.isLucky ? Color.sealText : .paper
                VStack(spacing: 3) {
                    Text(hour.zhi).font(.printed(15))
                    Text(hour.isLucky ? "吉" : "凶")
                        .font(.printed(15, hour.isLucky ? .black : .regular))
                        .foregroundStyle(isNow ? now : hour.isLucky ? .inkRed : .inkSoft)
                }
                .foregroundStyle(isNow ? now : .inkBlack)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { if isNow { hour.isLucky ? Color.sealRed : .inkBlack } }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("吉时：" + list(hours.filter(\.isLucky).map { "\($0.zhi) \($0.range)" }))
    }
}

/// The lucky hours of an English page. The block says how the hour of now is.
private struct LuckyHours: View {
    let almanac: Almanac
    let isToday: Bool

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Lucky hours").font(.printed(12, .regular)).foregroundStyle(Color.inkSoft)
                Text(almanac.luckyTimes).font(.printed(18, .black)).foregroundStyle(Color.inkRed)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 12)
            if isToday {
                let isLucky = almanac.hours[Almanac.currentHourIndex].isLucky
                VStack(spacing: 0) {
                    Text("Now").font(.printed(12, .regular))
                    Text(isLucky ? "Lucky" : "Unlucky").font(.printed(15, .black))
                }
                .foregroundStyle(isLucky ? Color.sealText : .paper)
                .frame(width: 78)
                .frame(maxHeight: .infinity)
                .background(isLucky ? Color.sealRed : .inkBlack)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct LeafFooter: View {
    let almanac: Almanac
    var body: some View {
        let l = almanac.lunar
        HStack(alignment: .top, spacing: 0) {
            fact(t("冲", "Clash"), l.dayChongShengXiao)
            fact(t("煞", "Avoid"), l.daySha)
            fact(t("喜神", "Joy"), l.dayPositionXiDesc)
            fact(t("财神", "Wealth"), l.dayPositionCaiDesc)
            Color.clear.frame(width: 38, height: 1)  // the lifted corner
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func fact(_ name: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Text(name).font(.printed(isChinese ? 13 : 12, .regular)).foregroundStyle(Color.inkSoft)
            Text(say(value)).font(.printed(isChinese ? 17 : 15, .black))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity)
    }
}
