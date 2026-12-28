import SwiftUI

struct MonthScreen: View {
    let day: Day
    let today: Day
    let open: (Day) -> Void
    @State private var month: Month?

    init(day: Day, today: Day, open: @escaping (Day) -> Void) {
        self.day = day
        self.today = today
        self.open = open
        _month = State(initialValue: Month(day))
    }

    var body: some View {
        let shown = month ?? Month(day)
        let year = Almanac.of(shown.firstDay + 14)
        Board(zh: year.yearTitle.zh, en: year.yearTitle.en) {
            if shown != Month(today) {
                SlipButton(zh: "本月", en: "This month") { withAnimation { month = Month(today) } }.transition(.offset(y: 60))
            }
        } content: {
            VStack(spacing: 14) {
                header(shown)
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 0) {
                        ForEach(Month.all) { month in
                            MonthGrid(month: month, today: today, open: open)
                                .dynamicTypeSize(...DynamicTypeSize.xxLarge)  // seven columns have no more room
                                .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $month)
                .padding(.horizontal, -13)  // to the inner line of the border
                MonthNotes(month: shown, open: open)
            }
            .sheet()
        }
        .animation(.spring(duration: 0.34, bounce: 0.28), value: shown == Month(today))
        .onChange(of: day) { month = Month(day) }
    }

    private func header(_ shown: Month) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: "\(shown.month)")
                .font(.numeral(72))
                .foregroundStyle(Color.inkBlack)
                .contentTransition(.numericText(value: Double(shown.index)))
                .animation(.snappy, value: shown)
            Text(t("\(shown.year)年", shown.firstDay.text(.dateTime.month(.wide).year()))).song(22, .black, relativeTo: .title3).lineLimit(1).minimumScaleFactor(0.5)
            Spacer(minLength: 0)
        }
    }
}

private struct MonthGrid: View {
    let month: Month
    let today: Day
    let open: (Day) -> Void
    @Environment(Store.self) private var store
    @TypeScale private var k

    var body: some View {
        // Sunday first, as wall calendars print it.
        let blanks = month.firstDay.weekday
        // Four, five or six weeks fill the same sheet, so a swipe does not move what is below.
        let weeks = (blanks + month.days.count + 6) / 7
        // An English name of a festival needs two lines.
        let row = (6 * (isChinese ? 70.0 : 78) * k - Double(weeks) * 2) / Double(weeks)
        VStack(spacing: 4) {
            WeekdayRow()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 2) {
                ForEach(0..<weeks * 7, id: \.self) { cell in
                    let day = month.firstDay + (cell - blanks)
                    if Month(day) == month {
                        Button { open(day) } label: { MonthCell(day: day, isToday: day == today).frame(height: row) }.buttonStyle(.plain)
                    } else {
                        Color.clear.frame(height: row)
                    }
                }
            }
        }
        .padding(.horizontal, 3)
    }
}

/// Sunday first, and only Sunday in red.
struct WeekdayRow: View {
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                Text((Day(2023, 1, 1) + i).text(.dateTime.weekday(isChinese ? .narrow : .abbreviated)))  // a Sunday
                    .song(15)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(i == 0 ? Color.inkRed : .inkBlack)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct MonthCell: View {
    let day: Day
    let isToday: Bool
    @Environment(Store.self) private var store
    @TypeScale private var k

    var body: some View {
        let almanac = Almanac.of(day)
        let holidays = Holiday.on(day, in: store.regions)
        let ink = inkColor(day, store.regions)
        VStack(spacing: 0) {
            Text(verbatim: "\(day.day)").font(.numeral(26 * k)).foregroundStyle(ink)
            Text(almanac.gridLabel)
                .song(isChinese ? 14 : almanac.gridLabelIsSpecial ? 11 : 14, almanac.gridLabelIsSpecial ? .black : .regular)
                .foregroundStyle(almanac.gridLabelIsSpecial ? ink : .inkSoft)
                .multilineTextAlignment(.center)
                .lineLimit(isChinese ? 1 : 3)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 1)
                .frame(height: isChinese ? nil : 29 * k, alignment: .top)  // one line or more, the dates stay in line
            HStack(spacing: 1) {
                ForEach(holidays) { holiday in
                    Text(holiday.kind == .work ? t("班", "W") : holiday.region.mark)
                        .foregroundStyle(holiday.kind == .work ? Color.inkBlack : .inkRed)
                }
            }
            .song(12.5, .black)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(height: 16 * k)
        }
        .padding(.top, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) { ThinRule().opacity(0.55).offset(y: -1.4) }
        .overlay { if isToday { Rectangle().strokeBorder(ink, lineWidth: 1.5).padding(1).overlay { Rectangle().strokeBorder(ink, lineWidth: 0.5).padding(-1.5) } } }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(([day.spoken, almanac.lunarDate] + almanac.festivals.map(say) + holidays.map { "\($0.region.name) \($0.kind == .work ? t("调休上班", "work day") : $0.name)" }).joined(separator: ", "))
    }
}

/// Festivals, solar terms and public holidays of the month, in date order.
private struct MonthNotes: View {
    let month: Month
    let open: (Day) -> Void
    @Environment(Store.self) private var store

    private struct Note: Identifiable {
        let day: Day, title: String, detail: String
        var end: Day
        var id: String { "\(day.jdn)\(title)\(detail)" }
        init(day: Day, title: String, detail: String) {
            self.day = day
            self.title = title
            self.detail = detail
            end = day
        }
        var dates: String { end == day ? "\(day.day)" : "\(day.day)–\(end.day)" }
    }

    /// A holiday that runs over several days is one line.
    private var notes: [Note] {
        dailyNotes.reduce(into: []) { lines, note in
            if let i = lines.lastIndex(where: { $0.title == note.title && $0.detail == note.detail && $0.end + 1 == note.day }) {
                lines[i].end = note.day
            } else {
                lines.append(note)
            }
        }
    }

    private var dailyNotes: [Note] {
        month.days.flatMap { day -> [Note] in
            let a = Almanac.of(day)
            let terms = (a.festivals + [a.term].compactMap { $0 }.filter { !a.festivals.contains($0) } + a.folkDays)
                .map { Note(day: day, title: say($0), detail: "") }
            let holidays = Dictionary(grouping: Holiday.on(day, in: store.regions)) { "\($0.kind)\($0.name)" }
                .sorted { $0.key < $1.key }
                .map { _, same in
                    let places = same.map(\.region.name).formatted(.list(type: .and).locale(AppLanguage.shared.locale))
                    let status = same[0].kind == .work ? t("调休上班", "work day") : t("公共假期", "public holiday")
                    let caution = same.contains(where: \.tentative) ? t("，马来西亚日期可能更改", ". Malaysia may change the date.") : ""
                    return Note(day: day, title: same[0].name, detail: "\(places) \(status)\(caution)")
                }
            return terms + holidays
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PrintRule().padding(.bottom, 8)
            ForEach(notes) { note in
                Button { open(note.day) } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Text(verbatim: note.dates)
                            .font(.numeral(22)).foregroundStyle(inkColor(note.day, store.regions))
                            .fixedSize()
                            .frame(width: 56, alignment: .leading)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(note.title).song(17)
                            if !note.detail.isEmpty { Text(note.detail).note().foregroundStyle(Color.inkSoft) }
                        }
                        Spacer()
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            if !Holiday.years.contains(month.year), store.regions.contains(.malaysia) || store.regions.contains(.singapore) {
                Text(t("马来西亚和新加坡的假期目前只有2027年的官方名单。", "Malaysia and Singapore holidays are in the app for 2027 only, from the official lists."))
                    .note().foregroundStyle(Color.inkSoft).padding(.top, 8)
            }
        }
    }
}
