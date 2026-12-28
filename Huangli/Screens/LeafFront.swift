import SwiftUI

/// The printed side of one day, set as a page of an old 黄历: the lunar day is the large one, and thin lines divide the page.
/// Its text follows the user's text size as far as one page has room. The back has the same facts up to the largest size.
/// With an accessibility text size the front is in large print, with fewer facts. The smallest screens have room only for that.
struct LeafFront: View {
    let day: Day
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { g in
            Group {
                if typeSize.isAccessibilitySize || g.size.height < 430 {
                    LargePrint(day: day, isShort: g.size.height <= 560)
                        .dynamicTypeSize(g.size.height > 560 ? .accessibility2 : g.size.height > 460 ? .accessibility1 : .xxxLarge)
                } else {
                    LeafPrint(day: day, tall: g.size.height - 30)
                        .dynamicTypeSize(...(g.size.height > 560 ? DynamicTypeSize.xxxLarge : g.size.height > 460 ? .xLarge : .large))
                }
            }
            .padding(PageFrame.width)
            .background(PageFrame())
            .padding(.horizontal, 11)
            .padding(.top, 18)
            .padding(.bottom, 12)
            .foregroundStyle(Color.inkBlack)
            .background { Rectangle().paper(.paper) }
        }
    }
}

/// For eyes that need very large text: the date, the lunar day, what the day is, and the first terms of 宜 and 忌.
private struct LargePrint: View {
    let day: Day
    /// A short screen has a smaller date and one note, so that the terms have their room.
    let isShort: Bool
    @Environment(Store.self) private var store

    var body: some View {
        let almanac = Almanac.of(day), notes = notes(of: almanac, in: store.regions)
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Text(verbatim: "\(day.day)").font(.numeral(isShort ? 54 : 76)).fixedSize()
                VStack(alignment: .leading, spacing: 0) {
                    Text(day.text(.dateTime.year().month(isChinese ? .wide : .abbreviated))).song(15, .black)
                    Text(day.text(.dateTime.weekday(.wide))).song(18)
                }
                .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
            .lineLimit(1)
            .foregroundStyle(inkColor(day, store.regions))
            .padding(.horizontal, 12)
            .frame(height: isShort ? 66 : 88)
            ThinRule()
            VStack(spacing: 2) {
                Text(almanac.lunarDate).song(isChinese ? 32 : 18, isChinese ? .brush : .black).lineLimit(1).foregroundStyle(inkColor(day, store.regions))
                ForEach(notes.prefix(isShort ? 1 : 2), id: \.self) { Text($0).song(14).lineLimit(2) }
            }
            .minimumScaleFactor(0.5)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
            PrintRule()
            if isChinese {
                HStack(spacing: 0) {
                    TermColumns(mark: .ji, terms: almanac.ji, isTight: true)
                    ThinRule(isUpright: true)
                    TermColumns(mark: .yi, terms: almanac.yi, isTight: true)
                }
                .frame(maxHeight: .infinity)
            } else {
                TermList(mark: .yi, terms: almanac.yi, isWide: true)
                ThinRule()
                TermList(mark: .ji, terms: almanac.ji, isWide: true)
            }
        }
    }
}

/// What the day is: festivals, holidays, or the days to the next solar term. A line does not break in the middle of 中国大陆.
func notes(of almanac: Almanac, in regions: Set<Region>) -> [String] {
    var all = (almanac.festivals + [almanac.term].compactMap { $0 }.filter { !almanac.festivals.contains($0) } + almanac.folkDays)
        .map(say)
    let holidays = Holiday.on(almanac.day, in: regions)
    for (i, holiday) in holidays.enumerated() where holidays.firstIndex(where: { $0.name == holiday.name }) == i {
        let name = holiday.name, places = list(holidays.filter { $0.name == name }.map(\.region.name)).replacing("中国大陆", with: "中\u{2060}国\u{2060}大\u{2060}陆")
        all.append(holiday.kind == .work ? t("\(places)调休上班", "Work day in \(places)") : t("\(places)：\(name)", "\(name), \(places)"))
    }
    return all.isEmpty ? [almanac.nextTerm] : all
}

private struct LeafPrint: View {
    let day: Day
    let tall: CGFloat
    @Environment(Store.self) private var store
    @TypeScale private var k

    var body: some View {
        let almanac = Almanac.of(day)
        let ink = inkColor(day, store.regions)
        VStack(spacing: 0) {
            SolarLine(almanac: almanac, notes: notes(of: almanac, in: store.regions), ink: ink).frame(height: max(64, 52 * k))
            ThinRule()
            Group { if isChinese { LunarDay(almanac: almanac, ink: ink) } else { EnglishLunarDay(almanac: almanac, ink: ink) } }
                .frame(height: max(90, min(tall * 0.40, tall - 325 * k)))  // a short page keeps room for the terms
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
                .frame(height: 53 * k)
            ThinRule()
            LeafFooter(almanac: almanac)
        }
    }
}

/// The solar date, and what the day is.
private struct SolarLine: View {
    let almanac: Almanac
    let notes: [String]
    let ink: Color

    var body: some View {
        let day = almanac.day
        HStack(spacing: 11) {
            Text(verbatim: "\(day.day)").font(.numeral(46)).foregroundStyle(ink).fixedSize()
            VStack(alignment: .leading, spacing: 0) {
                Text(day.text(.dateTime.year().month(isChinese ? .wide : .abbreviated)))  // the note beside it needs the room
                    .song(18, .black)
                Text(day.text(.dateTime.weekday(.wide))).song(17, .regular)
            }
            .foregroundStyle(ink)
            .fixedSize()
            Spacer(minLength: 0)
            Text(notes.joined(separator: "\n")).song(15).lineLimit(5).minimumScaleFactor(0.5).multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 12)
    }
}

/// The lunar day in the largest print of the page. The month is on its right, and the 干支 of year, month and day are on its left.
private struct LunarDay: View {
    let almanac: Almanac
    let ink: Color
    @TypeScale private var k

    var body: some View {
        GeometryReader { g in
            // One column when the page is deep enough for it. If not, three short ones from right to left.
            let isDeep = g.size.height >= 17 * k * 12
            let small = isDeep ? min(19 * k, g.size.height / 12) : min(19 * k, g.size.height / 4)
            let pillars = ["\(almanac.ganZhi.year)年", "\(almanac.ganZhi.month)月", "\(almanac.ganZhi.day)日"]
            let large = min(g.size.width * 0.36, (g.size.height - 10) / 1.9)
            HStack(spacing: 0) {
                (isDeep ? AnyLayout(VStackLayout(spacing: small * 0.7)) : AnyLayout(HStackLayout(spacing: small * 0.3))) {
                    ForEach(pillars, id: \.self) { Vertical($0, size: small) }
                }
                .environment(\.layoutDirection, .rightToLeft)
                .frame(width: isDeep ? 46 : small * 3.6 + 16)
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
    @TypeScale private var k

    var body: some View {
        GeometryReader { g in
            let isShort = g.size.height < 170  // then the month stands beside the number
            let large = isShort ? g.size.height - 56 * k : min(g.size.width * 0.46, (g.size.height - 98 * k) * 1.05)
            VStack(spacing: 0) {
                (isShort ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 0))) {
                    Text(almanac.monthName).song(19, .regular)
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
                .frame(height: 50 * k)
            }
        }
    }

    private func pillar(_ name: String, _ pair: String) -> some View {
        VStack(spacing: 0) {
            Text(name).song(14, .regular).foregroundStyle(Color.inkSoft)
            Text(sayPillar(pair)).song(16)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// 宜 or 忌, cut white into a small block. It stands at the head of its list.
private struct Mark: View {
    enum Kind { case yi, ji }
    let kind: Kind
    @ScaledMetric private var side = Self.side
    static let side = 30.0

    var body: some View {
        Text(kind == .yi ? t("宜", "Good for") : t("忌", "Avoid")).song(isChinese ? 21 : 17, isChinese ? .brush : .black)
            .fixedSize()
            .padding(.horizontal, isChinese ? 0 : 10)
            .foregroundStyle(kind == .yi ? Color.sealText : .paper)
            .frame(width: isChinese ? side : nil, height: side)
            .background(kind == .yi ? Color.sealRed : .inkBlack)
    }
}

private struct TermList: View {
    let mark: Mark.Kind
    let terms: [String]
    /// The list has the full width of the page, so the number of the other terms stands beside the mark.
    var isWide = false
    @TypeScale private var k

    var body: some View {
        ViewThatFits(in: .vertical) {
            ForEach([10, 9, 8, 7, 6, 5, 4, 3, 2, 1], id: \.self, content: rows)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding([.horizontal, .top], 12)
    }

    private func rows(_ limit: Int) -> some View {
        let terms = orNothing(terms)
        let more = Text("+\(terms.count - limit) on the back").song(isWide ? 12 : 15, .regular).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Color.inkSoft)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Mark(kind: mark)
                if isWide, terms.count > limit { more }
            }
            .padding(.bottom, 6)
            ForEach(terms.prefix(limit), id: \.self) { term in
                Text(say(term)).song(18).lineLimit(1).minimumScaleFactor(0.45).frame(height: (isWide ? 23 : 26) * k)
            }
            if !isWide, terms.count > limit { more.frame(height: 24 * k) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Terms in columns from top to bottom, and the columns from right to left, with a line between two columns.
struct TermColumns: View {
    fileprivate let mark: Mark.Kind
    let terms: [String]
    /// Large print puts the columns nearer to each other.
    var isTight = false
    private static let gap = 0.5
    @TypeScale private var k
    private var pitch: Double { (isTight ? 24 : 29) * k }
    private var line: Double { 21 * k }

    /// Fills each column until the next term does not fit. `depth` is the height of a column in characters, and `head` is what the mark takes from the first one.
    static func set(_ terms: [String], depth: Double, head: Double = 0) -> [[String]] {
        terms.reduce(into: []) { columns, term in
            let used = columns.last.map { $0.reduce(columns.count == 1 ? head : 0) { $0 + Double($1.count) + gap } } ?? .infinity
            if used + Double(term.count) <= depth { columns[columns.count - 1].append(term) } else { columns.append([term]) }
        }
    }

    var body: some View {
        GeometryReader { g in
            let terms = orNothing(terms), all = Self.set(terms, depth: (g.size.height - 20) / line, head: Mark.side / 21 + Self.gap)
            let room = max(1, Int((g.size.width - 12 * k) / pitch))
            // The last column says how many terms are only on the back.
            let shown = all.count <= room ? all : Array(all.prefix(room - 1))
            let left = terms.count - shown.joined().count
            HStack(alignment: .top, spacing: 0) {
                Spacer(minLength: 0)
                if left > 0 { Vertical("背面\(left)项", size: line * 0.72, .regular).foregroundStyle(Color.inkSoft).frame(width: pitch) }
                ForEach(Array(shown.enumerated()).reversed(), id: \.offset) { i, column in
                    ThinRule(isUpright: true).opacity(0.55).padding(.vertical, -10)
                    VStack(spacing: line * Self.gap) {
                        if i == 0 { Mark(kind: mark) }
                        ForEach(column, id: \.self) { Vertical($0, size: line / 1.1) }
                    }
                    .frame(width: pitch - 0.6 + (i == 0 ? 12 * k : 0))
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
                    Text(hour.zhi).song(17)
                    Text(hour.isLucky ? "吉" : "凶")
                        .song(17, hour.isLucky ? .black : .regular)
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
                Text("Lucky hours").song(14, .regular).foregroundStyle(Color.inkSoft)
                Text(almanac.luckyTimes).song(19, .black).foregroundStyle(Color.inkRed)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 12)
            if isToday {
                let isLucky = almanac.hours[Almanac.currentHourIndex].isLucky
                VStack(spacing: 0) {
                    Text("Now").song(14, .regular)
                    Text(isLucky ? "Lucky" : "Unlucky").song(17, .black)
                }
                .foregroundStyle(isLucky ? Color.sealText : .paper)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 4)
                .frame(width: 84)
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
            Text(name).song(isChinese ? 15 : 14, .regular).foregroundStyle(Color.inkSoft)
            Text(say(value)).song(isChinese ? 19 : 17, .black)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.vertical, 5)
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity)
    }
}
