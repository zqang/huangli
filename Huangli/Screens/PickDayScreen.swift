import SwiftUI

/// 择日: the next six months as almanac pages, with a red circle on each day that suits one activity.
struct PickDayScreen: View {
    let today: Day
    let open: (Day) -> Void
    @Environment(Store.self) private var store
    @State private var activity = Activity.marry
    @State private var freeDaysOnly = false
    @State private var results: [Day] = []
    @State private var chosen: Day?
    @State private var isDone = false

    enum Activity: String, CaseIterable {
        case marry = "嫁娶", engage = "订婚", move = "搬家", open = "开业", sign = "签约", build = "装修", travel = "出行"
        case bed = "安床", pray = "祈福", school = "入学", hair = "理发", doctor = "求医", burial = "安葬"
        var en: String {
            switch self {
            case .marry: "Marry"
            case .engage: "Get engaged"
            case .move: "Move house"
            case .open: "Open shop"
            case .sign: "Sign"
            case .build: "Renovate"
            case .travel: "Travel"
            case .bed: "Set up a bed"
            case .pray: "Worship"
            case .school: "Start school"
            case .hair: "Cut hair"
            case .doctor: "See a doctor"
            case .burial: "Bury"
            }
        }
        /// The almanac's own words for the activity.
        var terms: Set<String> {
            switch self {
            case .marry: ["嫁娶"]
            case .engage: ["订盟", "纳采", "订婚"]
            case .move: ["入宅", "移徙"]
            case .open: ["开市"]
            case .sign: ["立券", "交易", "立券交易"]
            case .build: ["动土", "修造", "起基动土"]
            case .travel: ["出行"]
            case .bed: ["安床"]
            case .pray: ["祭祀", "祈福"]
            case .school: ["入学"]
            case .hair: ["理发"]
            case .doctor: ["求医", "治病", "求医疗病"]
            case .burial: ["安葬"]
            }
        }
    }

    private struct Query: Equatable { let activity: Activity, freeDaysOnly: Bool, zodiac: Int? }
    private var lastDay: Day { today + 182 }

    var body: some View {
        Board(zh: "择吉日", en: "Lucky days", back: .more) {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("要做什么？", "What do you plan to do?")).song(24, .brush, relativeTo: .title2)
                Choice(options: Activity.allCases.map { .init(value: $0, zh: $0.rawValue, en: $0.en) }, selection: $activity)
                Toggle(t("只看周末和公共假期", "Weekends and public holidays only"), isOn: $freeDaysOnly)
                    .toggleStyle(StampToggle(mark: t("休", "Yes")))
                if let mine = store.birth?.zodiacIndex {
                    Text(t("已避开冲\(Zodiac.animals[mine])的日子。", "Days that clash with your sign, the \(say(Zodiac.animals[mine])), are left out."))
                        .note().foregroundStyle(Color.inkSoft)
                }
            }
            .sheet()

            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(!isDone && results.isEmpty ? t("正在翻黄历", "Reading the almanac") : t("未来半年有\(results.count)天", "\(results.count) days in the next six months")).song(24, .brush, relativeTo: .title2)
                        .contentTransition(.numericText(value: Double(results.count)))
                    Text(isDone && results.isEmpty
                         ? t("这半年没有合适的日子。换一件事，或关掉周末筛选。", "No day fits. Choose another activity, or turn off the weekend filter.")
                         : t("红圈是宜\(activity.rawValue)的日子，双圈又是黄道吉日。", "A red circle marks a day that fits. Two circles mark a day that is also lucky by the Yellow Road."))
                        .note().foregroundStyle(Color.inkSoft)
                }
                let lucky = Set(results)
                ForEach(Month(today).index...Month(lastDay).index, id: \.self) { index in
                    LuckyMonth(month: Month(index: index), range: today...lastDay, lucky: lucky, chosen: $chosen)
                }
                .id(activity)
            }
            .sheet()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let chosen {
                Button { open(chosen) } label: { slip(chosen).id(chosen).transition(.push(from: .bottom)) }
                    .buttonStyle(.plain)
                    .clipped()
                    .background { TornSheet().fill(Color.paper).shadow(color: .black.opacity(0.4), radius: 9) }
                    .overlay { TornSheet().worn() }
                    .padding(.horizontal, 16)
            }
        }
        .animation(.snappy(duration: 0.28), value: chosen)
        .task(id: Query(activity: activity, freeDaysOnly: freeDaysOnly, zodiac: store.birth?.zodiacIndex)) { await search() }
    }

    /// The chosen day on a slip that lies on the pages. A tap turns the pad to it.
    private func slip(_ day: Day) -> some View {
        let a = Almanac.of(day), away = day - today
        return HStack(spacing: 14) {
            Text(verbatim: "\(day.day)").font(.numeral(44)).foregroundStyle(inkColor(day, store.regions)).frame(minWidth: 54)
            VStack(alignment: .leading, spacing: 1) {
                Text(day.text(.dateTime.year().month(.abbreviated).weekday(.wide))).song(17)
                Text(t("\(a.lunarDate) \(a.lunar.zhiXing)日 冲\(a.lunar.dayChongShengXiao)", "\(a.lunarDate). Clash: \(say(a.lunar.dayChongShengXiao))"))
                    .song(16, .regular, relativeTo: .subheadline).foregroundStyle(Color.inkSoft)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 1) {
                Text(away == 0 ? t("今天", "Today") : t("\(away)天后", "in \(away) days")).song(16, .regular, relativeTo: .subheadline)
                Text(t("翻到这天", "Open")).song(16, .black, relativeTo: .subheadline).foregroundStyle(Color.inkRed)
            }
        }
        .foregroundStyle(Color.inkBlack)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// LunarSwift must stay on the main actor, so the scan gives way to the screen every 20 days.
    private func search() async {
        isDone = false
        var found: [Day] = []
        let clash = store.birth.map { ($0.zodiacIndex + 6) % 12 }
        for day in (today.jdn...lastDay.jdn).map(Day.init(jdn:)) {
            if (day - today) % 20 == 0 { await Task.yield(); if Task.isCancelled { return } }
            if freeDaysOnly, ![0, 6].contains(day.weekday), !Holiday.on(day, in: store.regions).contains(where: { $0.kind != .work }) { continue }
            let a = Almanac.of(day)
            if let clash, a.lunar.dayZhi == Zodiac.branches[clash] { continue }
            if !activity.terms.isDisjoint(with: a.yi), activity.terms.isDisjoint(with: a.ji) { found.append(day) }
        }
        withAnimation(.snappy) { results = found }
        if chosen.map(found.contains) != true { chosen = found.first }
        isDone = true
    }
}

/// One month, Sunday first. Only the circled days are buttons.
private struct LuckyMonth: View {
    let month: Month
    let range: ClosedRange<Day>
    let lucky: Set<Day>
    @Binding var chosen: Day?
    @Environment(Store.self) private var store

    var body: some View {
        let first = max(month.firstDay, range.lowerBound), last = min(Month(index: month.index + 1).firstDay + -1, range.upperBound)
        let start = first + -first.weekday
        VStack(alignment: .leading, spacing: 4) {
            Text(month.firstDay.text(.dateTime.year().month(.wide))).song(18, .black, relativeTo: .headline)
            WeekdayRow().accessibilityHidden(true)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                ForEach(0..<(last - start + 1), id: \.self) { cell in
                    let day = start + cell
                    if day < first {
                        Color.clear
                    } else if lucky.contains(day) {
                        Button { chosen = day } label: { CircledDay(day: day, isChosen: chosen == day, ink: inkColor(day, store.regions)) }.buttonStyle(.plain)
                    } else {
                        Text(verbatim: "\(day.day)").font(.numeral(17)).foregroundStyle(Color.inkSoft.opacity(0.75)).frame(height: 45).accessibilityHidden(true)
                    }
                }
            }
        }
    }
}

private struct CircledDay: View {
    let day: Day
    let isChosen: Bool
    let ink: Color
    @State private var drawn = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isYellow = Almanac.of(day).isYellowDay
        Text(verbatim: "\(day.day)")
            .font(.numeral(22))
            .foregroundStyle(isChosen ? Color.sealText : ink)
            .frame(maxWidth: .infinity)
            .frame(height: 45)
            .background { if isChosen { Circle().fill(Color.sealRed).padding(isYellow ? 7 : 5) } }
            .overlay {
                BrushCircle(drawn: drawn).fill(Color.inkRed).aspectRatio(1, contentMode: .fit)
                if isYellow { BrushCircle(drawn: drawn).fill(Color.inkRed).aspectRatio(1, contentMode: .fit).padding(5).rotationEffect(.degrees(70)) }
            }
            .contentShape(.rect)
            .onAppear {
                if reduceMotion { drawn = 1 } else { withAnimation(.easeOut(duration: 0.4).delay(Double(day.day) * 0.012)) { drawn = 1 } }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(day.spoken + (isYellow ? t("，黄道吉日", ", Yellow Road lucky day") : ""))
            .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }
}
