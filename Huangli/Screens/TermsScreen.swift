import SwiftUI

/// The year as a wheel, as almanacs print the 24 节气: winter solstice at the bottom, summer solstice at the top.
struct TermsScreen: View {
    let today: Day
    let open: (Day) -> Void
    @State private var showsFestivals = false
    @State private var year: Int
    @State private var entries: [Entry] = []
    @State private var chosen: Entry?
    @ScaledMetric private var cell: CGFloat = 132
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Late in December the next term is already in the next year.
    init(today: Day, open: @escaping (Day) -> Void) {
        self.today = today
        self.open = open
        _year = State(initialValue: Almanac.of(today).lunar.nextJieQi.solar.year)
    }

    struct Entry: Identifiable, Equatable {
        let day: Day, name: String
        /// The time at which a solar term starts. A festival has its lunar date instead.
        var clock: String?
        var detail: String { clock ?? Almanac.of(day).lunarDate }
        var id: String { "\(day.jdn)\(name)" }
        /// The season of the day after, because a season can start late in the evening.
        var ink: Color { [.inkGreen, .inkRed, .inkEarth, .inkBlue][Almanac.of(day + 1).season] }
    }

    private struct Query: Equatable { let year: Int, showsFestivals: Bool }

    var body: some View {
        Board(zh: "节气与节日", en: "Terms and festivals", back: .more) {
            let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 14)) : AnyLayout(HStackLayout(spacing: 18))
            row {
                Roller(name: t("年份", "Year"), values: Day.first.year...Day.last.year, value: $year, font: .numeral(34)).frame(width: 108)
                Choice(options: [.init(value: false, zh: "二十四节气", en: "Solar terms"), .init(value: true, zh: "传统节日", en: "Festivals")],
                       selection: $showsFestivals, brush: .straw, cell: 120)
            }
            .redCard()
            .belowRail()

            VStack(spacing: 14) {
                if !typeSize.isAccessibilitySize, let chosen {
                    YearWheel(entries: entries, today: today, chosen: chosen, choose: { self.chosen = $0 }, open: open)
                    PrintRule()
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: isChinese || !showsFestivals ? cell : 240), spacing: 14, alignment: .topLeading)], alignment: .leading, spacing: 12) {
                    ForEach(entries) { entry in
                        Button { open(entry.day) } label: {
                            HStack(alignment: .firstTextBaseline) {
                                Text(say(entry.name)).song(isChinese ? 18 : 16).foregroundStyle(entry.ink)
                                Spacer(minLength: 4)
                                VStack(alignment: .trailing, spacing: 1) {
                                    Text(entry.day.text(.dateTime.month(.abbreviated).day()))
                                    Text(entry.detail).note().foregroundStyle(Color.inkSoft)
                                }
                                .song(16, .regular, relativeTo: .subheadline)
                            }
                            .frame(minHeight: 44, alignment: .top)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                    }
                }
                if !showsFestivals {
                    Text(t("时间是东八区时间，适用于马来西亚、新加坡和中国。", "Times are UTC+8, for Malaysia, Singapore and China."))
                        .note().foregroundStyle(Color.inkSoft).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .sheet()
        }
        .task(id: Query(year: year, showsFestivals: showsFestivals)) {
            // A flick passes many years. Only the one it stops on is worked out.
            if !entries.isEmpty { try? await Task.sleep(for: .milliseconds(160)) }
            if Task.isCancelled { return }
            entries = showsFestivals
                ? Almanac.festivals(in: year).map { Entry(day: $0.day, name: $0.name) }
                : Almanac.terms(in: year).map { Entry(day: $0.day, name: $0.name, clock: $0.clock) }
            chosen = entries.first { $0.day >= today } ?? entries.last
        }
    }
}

private struct YearWheel: View {
    let entries: [TermsScreen.Entry]
    let today: Day
    let chosen: TermsScreen.Entry
    let choose: (TermsScreen.Entry) -> Void
    let open: (Day) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let hasTerms = entries.count == 24
            let r = g.size.width / 2, step = 2 * Double.pi / Double(entries.count)
            // The last entry of the year is at the bottom, and the year runs clockwise.
            let angle = { (i: Double) in Double.pi / 2 + (i + 1) * step }
            let at = { (i: Double, radius: Double) in CGPoint(x: r + cos(angle(i)) * radius, y: r + sin(angle(i)) * radius) }

            ForEach(Array(entries.enumerated()), id: \.element.id) { i, entry in
                Path { $0.addArc(center: CGPoint(x: r, y: r), radius: r - 72, startAngle: .radians(angle(Double(i))), endAngle: .radians(angle(Double(i) + 1)), clockwise: false) }
                    .stroke(entry.ink, lineWidth: 5)
                // Each month has two solar terms, so its name goes between them.
                if hasTerms, i.isMultiple(of: 2) {
                    Text(entry.day.text(.dateTime.month(.abbreviated)))
                        .font(.printed(12.5, .regular)).foregroundStyle(Color.inkSoft).fixedSize()
                        .position(at(Double(i) + 0.5, r - 55))
                        .accessibilityHidden(true)
                }
                Button { choose(entry) } label: {
                    VStack(spacing: hasTerms ? -1 : 0) {
                        if hasTerms, !isChinese {
                            Text(verbatim: "\(entry.day.day)").font(.numeral(19))  // English names have no room, so the plate has the dates
                        } else if !isChinese {
                            Text(entry.day.text(.dateTime.month(.abbreviated).day())).font(.printed(15, entry == chosen ? .black : .bold))
                        } else if hasTerms {
                            ForEach(Array(entry.name).enumerated(), id: \.offset) { Text(String($0.element)) }
                        } else {
                            Text(entry.name)
                            Text(entry.day.text(.dateTime.month(.abbreviated).day())).font(.printed(12.5, .regular)).foregroundStyle(Color.inkSoft)
                        }
                    }
                    .font(.printed(min(15.5, r * 0.09), entry == chosen ? .black : .bold))  // neighbours touch on a 375 pt phone
                    .foregroundStyle(entry.ink)
                    .fixedSize()
                    .frame(width: hasTerms ? 38 : 62, height: 44)
                    .overlay { BrushCircle(drawn: entry == chosen ? 1 : 0).fill(Color.inkRed).padding(hasTerms ? -2 : -5).opacity(entry == chosen ? 1 : 0) }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .position(at(Double(i), r - (hasTerms ? 23 : 32)))
                .accessibilityHidden(true)  // the table below has the same facts in order
            }

            if let i = entries.lastIndex(where: { $0.day <= today }), today.year == chosen.day.year {
                let next = i + 1 < entries.count ? entries[i + 1].day : Day(today.year + 1, 1, 5)
                Circle().fill(Color.inkBlack).stroke(Color.paper, lineWidth: 2).frame(width: 14, height: 14)
                    .position(at(Double(i) + Double(today - entries[i].day) / Double(max(1, next - entries[i].day)), r - 72))
            }

            Button { open(chosen.day) } label: {
                let away = chosen.day - today
                VStack(spacing: 3) {
                    Text(say(chosen.name)).font(.printed(isChinese ? min(34, r * 0.19) : min(23, r * 0.13), .black)).foregroundStyle(chosen.ink).multilineTextAlignment(.center)
                    Text(isChinese || chosen.clock != nil ? "\(chosen.day.text(.dateTime.month(.abbreviated).day())) \(chosen.detail)" : chosen.detail).font(.printed(16)).lineLimit(1).minimumScaleFactor(0.7)
                    if away >= 0 { Text(away == 0 ? t("今天", "Today") : t("还有\(away)天", "in \(away) days")).font(.printed(15, .regular)) }
                    Text(t("翻到这天", "Open")).font(.printed(16, .black)).foregroundStyle(Color.inkRed).padding(.top, 4)
                }
                .frame(width: (r - 80) * 1.7)
                .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .position(x: r, y: r)
            .id(chosen.id)
            .transition(.opacity)
        }
        .aspectRatio(1, contentMode: .fit)
        .background {
            // The edge of the plate, as on the zodiac compass.
            Circle().stroke(Color.inkBlack, lineWidth: 2).padding(-6)
            Circle().stroke(Color.inkBlack, lineWidth: 0.6).padding(-2)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 5)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.32), value: chosen)
        .sensoryFeedback(.selection, trigger: chosen)
    }
}
