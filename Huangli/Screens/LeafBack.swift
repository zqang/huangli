import SwiftUI

/// The small print: everything the front has no room for, in text that follows the user's text size.
struct LeafBack: View {
    let day: Day
    let turnBack: () -> Void
    @Environment(Store.self) private var store

    var body: some View {
        let a = Almanac.of(day), l = a.lunar
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(a.lunarDate).song(isChinese ? 28 : 23, isChinese ? .brush : .black, relativeTo: .title2)
                    ForEach(notes(of: a, in: store.regions), id: \.self) { Text($0).song(17) }
                }
                .padding(.trailing, 52)
                terms(t("宜", "Good for"), a.yi)
                terms(t("忌", "Avoid"), a.ji)

                VStack(alignment: .leading, spacing: 10) {
                    line(t("冲煞", "Clash"), t("冲\(l.dayChongShengXiao) 煞\(l.daySha)", "\(say(l.dayChongShengXiao)), \(say(l.daySha).lowercased())"), t("生肖属\(l.dayChongShengXiao)的人今天多留心", "People born in the year of the \(say(l.dayChongShengXiao)) take care. The \(say(l.daySha).lowercased()) is the bad direction."))
                    line(t("值日", "Day officer"), t("\(l.zhiXing)日", say(l.zhiXing)))
                    line(t("天神", "Day god"), t("\(l.dayTianShen) \(l.dayTianShenType)", say(l.dayTianShen)), note(a.isYellowDay ? "Yellow Road, a lucky day" : "Black Road, an unlucky day"))
                    line(t("二十八宿", "Lunar mansion"), a.mansion)
                    line(t("纳音", "Na Yin"), say(l.dayNaYin))
                    line(t("喜神", "God of Joy"), say(l.dayPositionXiDesc))
                    line(t("财神", "God of Wealth"), say(l.dayPositionCaiDesc))
                    line(t("福神", "God of Fortune"), say(l.dayPositionFuDesc))
                    line(t("胎神", "Foetus god"), a.foetusPlace, note("Expectant mothers leave this spot undisturbed."))
                    line(t("彭祖百忌", "Peng Zu's taboos"), say(l.pengZuGan))
                    line("", say(l.pengZuZhi))
                    // The names of these stars have no English form.
                    if isChinese {
                        line(t("吉神宜趋", "Lucky stars"), l.dayJiShen.joined(separator: " "), nil)
                        line(t("凶煞宜忌", "Unlucky stars"), l.dayXiongSha.joined(separator: " "), nil)
                    }
                    line(t("月相", "Moon"), a.moon)
                    line(t("物候", "Season sign"), say(l.wuHou))
                    if let cold = a.coldCount { line(t("数九", "Cold days"), cold, note("The count of nine times nine days after Winter Solstice")) }
                    if let hot = a.hotCount { line(t("三伏", "Dog days"), hot, note("The hottest days of summer")) }
                }

                Text(t("时辰", "Two-hour periods")).song(22, .brush, relativeTo: .title3)
                ForEach(a.hours) { hour in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(sayPillar(hour.time.ganZhi)).song(isChinese ? 18 : 16).frame(width: isChinese ? nil : 72, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(hour.range)  \(hour.isLucky ? t("吉", "Lucky") : t("凶", "Unlucky"))")
                                .foregroundStyle(hour.isLucky ? Color.inkRed : .inkSoft)
                                .bold(hour.isLucky)
                            Text("\(t("宜", "Good for:")) \(plain(hour.time.yi))")
                            Text("\(t("忌", "Avoid:")) \(plain(hour.time.ji))").foregroundStyle(Color.inkSoft)
                        }
                        .song(16, .regular, relativeTo: .subheadline)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
        }
        .scrollBounceBehavior(.basedOnSize)
        .padding(PageFrame.width)
        .background(PageFrame())
        .padding(.horizontal, 11)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .foregroundStyle(Color.inkBlack)
        .tint(.inkRed)
        .background { Rectangle().paper(.paperBack) }
        .overlay(alignment: .topTrailing) { TurnedCorner(action: turnBack) }
    }

    /// A remark that only an English reader needs.
    private func note(_ english: String) -> String? { isChinese ? nil : english }

    private func plain(_ terms: [String]) -> String {
        let real = terms.filter { $0 != "无" }
        if real.isEmpty { return t("无", "nothing") }
        return isChinese ? real.joined(separator: " ") : real.map { say($0).lowercased() }.joined(separator: ", ")
    }

    private func terms(_ title: String, _ terms: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).song(22, .brush, relativeTo: .title3)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: isChinese ? 72 : 130), alignment: .topLeading)], alignment: .leading, spacing: 8) {
                ForEach(orNothing(terms), id: \.self) { Text(say($0)).song(17) }
            }
        }
    }

    private func line(_ name: String, _ value: String, _ note: String? = nil) -> some View {
        ColumnRow(width: isChinese ? 72 : 104) {
            Text(name).song(16, .regular, relativeTo: .subheadline).foregroundStyle(Color.inkSoft)
        } content: {
            VStack(alignment: .leading, spacing: 2) {
                Text(value).song(17)
                if let note { Text(note).note().foregroundStyle(Color.inkSoft) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The corner of the leaf is folded over and shows a piece of its front. A tap turns the whole leaf.
private struct TurnedCorner: View {
    let action: () -> Void
    private let side = 76.0

    var body: some View {
        Button(action: action) {
            ZStack {
                Path { $0.addLines([.zero, CGPoint(x: side, y: 0), CGPoint(x: side, y: side)]) }.fill(Color.paper.shadow(.inner(color: .black.opacity(0.3), radius: 5, x: -2, y: 3)))
                Path { $0.addLines([.zero, CGPoint(x: side, y: side), CGPoint(x: 0, y: side)]) }
                    .fill(LinearGradient(stops: [.init(color: .paper.mix(with: .white, by: 0.12), location: 0.35), .init(color: .paper.mix(with: .black, by: 0.18), location: 0.5)], startPoint: .bottomLeading, endPoint: .topTrailing))
                    .shadow(color: .black.opacity(0.35), radius: 4, x: -2, y: 3)
                Text(t("正面", "Front")).font(.printed(15)).foregroundStyle(Color.inkRed).rotationEffect(.degrees(45)).position(x: side * 0.34, y: side * 0.66)
            }
            .frame(width: side, height: side)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t("翻回正面", "Turn to the front"))
    }
}
