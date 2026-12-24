import SwiftUI

/// 庚帖: the red card on which a family writes a person's year, month, day and hour of birth.
/// The four pillars under the rollers are the real chart, and they change as the rollers turn.
struct BirthCard: View {
    let existing: Birth?
    let today: Day
    /// nil deletes the birth date.
    let done: (Birth?) -> Void
    @State private var day: Day
    @State private var knowsTime: Bool
    @State private var hour: Int
    @State private var minute: Int
    @State private var isMale: Bool

    init(existing: Birth?, today: Day, done: @escaping (Birth?) -> Void) {
        self.existing = existing
        self.today = today
        self.done = done
        _day = State(initialValue: existing.map { Day($0.year, $0.month, $0.day) } ?? Day(1995, 6, 15))
        _knowsTime = State(initialValue: existing?.hour != nil)
        _hour = State(initialValue: existing?.hour ?? 12)
        _minute = State(initialValue: existing?.minute ?? 0)
        _isMale = State(initialValue: existing?.isMale ?? true)
    }

    private var birth: Birth {
        let (y, m, d) = day.ymd
        return Birth(year: y, month: m, day: d, hour: knowsTime ? hour : nil, minute: knowsTime ? minute : 0, isMale: isMale)
    }

    var body: some View {
        let birth = birth, chart = birth.chart
        let animal = Zodiac.animals[birth.zodiacIndex]
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("庚帖", "Birth card")).song(isChinese ? 32 : 26, isChinese ? .brush : .black, relativeTo: .title)
                    Text(t("写下生辰，就能看每天的运势。", "Set your birth date to read each day's fortune.")).song(16, .regular, relativeTo: .subheadline)
                }
                Spacer(minLength: 8)
                Text(say(animal)).font(isChinese ? .printed(34, .brush) : .printed(15, .black)).fixedSize()
                    .frame(width: isChinese ? 56 : 72, height: isChinese ? 56 : 72)
                    .overlay {
                        Circle().strokeBorder(lineWidth: 2)
                        Circle().inset(by: 4).strokeBorder(lineWidth: 0.6)
                    }
            }

            HStack(alignment: .top, spacing: 7) {
                DateRollers(day: $day, range: Day.first...today, under: [chart.year, chart.month, chart.day])
                NamedRoller(name: t("时", "Hour"), values: 0...23, value: $hour, under: knowsTime ? chart.time : nil, isShut: !knowsTime)
                NamedRoller(name: t("分", "Min"), values: 0...59, value: $minute, isShut: !knowsTime) { $0 < 10 ? "0\($0)" : "\($0)" }
            }

            Text(t("农历\(Almanac.of(day).lunarDate)", Almanac.of(day).lunarDate)).song(18)

            Toggle(t("知道出生时间", "I know the birth time"), isOn: $knowsTime)
                .toggleStyle(StampToggle(mark: t("知", "Yes"), ink: .straw, paper: .redPaper))

            Choice(options: [.init(value: true, zh: "男", en: "Male"), .init(value: false, zh: "女", en: "Female")], selection: $isMale, brush: .straw)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(t("性别", "Sex"))

            Button(existing == nil ? t("看今日运势", "See today's fortune") : t("保存", "Save")) { done(birth) }
                .buttonStyle(LabelButton())
            Text(t("传统八字用性别来看感情和排大运。资料只留在这台手机里。", "Traditional readings use sex for love and for the ten-year cycles. All of this stays on this phone."))
                .note()
            if existing != nil {
                Button(t("删除生辰", "Delete birth date"), role: .destructive) { done(nil) }
                    .song(16, .regular, relativeTo: .subheadline).underline()
                    .frame(minHeight: 44)
            }
        }
        .buttonStyle(.plain)
        .redCard()
    }
}
