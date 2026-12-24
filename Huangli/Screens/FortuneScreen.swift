import SwiftUI

struct FortuneScreen: View {
    let today: Day
    @Binding var path: [Birth]
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isEditing = false

    var body: some View {
        NavigationStack(path: $path) {
            Board(zh: "今日运势", en: "Today's fortune", firstSheet: isEditing) {
                if store.birth != nil {
                    SlipButton(zh: isEditing ? "取消" : "生辰", en: isEditing ? "Cancel" : "Birth date", spoken: isEditing ? nil : t("改生辰", "Edit birth date")) {
                        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.5)) { isEditing.toggle() }
                    }
                }
            } content: {
                if let birth = store.birth, !isEditing {
                    FortuneSheet(birth: birth, day: today).id("\(today.jdn) \(birth)")
                        .transition(.asymmetric(insertion: reduceMotion ? .opacity : .identity, removal: .opacity))
                    NavigationLink(value: birth) {
                        HStack(spacing: 18) {
                            if isChinese {
                                Text("我的八字").song(24, .brush, relativeTo: .title2)
                                Spacer(minLength: 0)
                                ForEach(birth.pillars.split(separator: " "), id: \.self) { pillar in
                                    VStack(spacing: 0) { ForEach(Array(pillar), id: \.self) { Text(String($0)).song(26, .brush, relativeTo: .title2) } }
                                }
                            } else {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("My birth chart").song(21, .black, relativeTo: .title2)
                                    Text(birth.spokenPillars).song(16, .regular, relativeTo: .subheadline).multilineTextAlignment(.leading)
                                }
                            }
                        }
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .redCard()
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(t("我的八字", "My birth chart"))
                        .accessibilityValue(birth.spokenPillars)
                    }
                    .buttonStyle(LeafPress())
                } else {
                    BirthCard(existing: store.birth, today: today) { new in
                        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.5)) {
                            store.birth = new
                            isEditing = false
                        }
                    }
                    .transition(reduceMotion ? .opacity : .modifier(active: Fold(isClosed: true), identity: Fold(isClosed: false)))
                    .belowRail()
                    .zIndex(1)
                }
                ZodiacSheet(day: today, mine: store.birth?.zodiacIndex)
            }
            .navigationDestination(for: Birth.self) { ChartScreen(birth: $0) }
        }
    }
}

/// The card opens and closes along its top edge.
private struct Fold: ViewModifier {
    let isClosed: Bool
    func body(content: Content) -> some View {
        content.rotation3DEffect(.degrees(isClosed ? -90 : 0), axis: (1, 0, 0), anchor: .top, perspective: 0.4)
    }
}

/// Cinnabar on yellow paper. The verdicts are stamped one after another.
private struct FortuneSheet: View {
    let birth: Birth
    let day: Day
    @State private var stamped = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let f = Fortune(birth: birth, day: day)
        let a = Almanac.of(day)
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("\(a.lunarDate) \(a.ganZhi.day)日", "\(a.lunarDate). \(sayPillar(a.ganZhi.day)) day")).song(16)
                    Text(f.headline).song(isChinese ? 30 : 26, isChinese ? .brush : .black, relativeTo: .title).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Seal(text: f.verdict.seal, size: 78).modifier(Stamp(isDown: stamped > 0, tilt: -6))
            }

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Fortune.Area.allCases) { area in
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t(area.zh, area.en)).song(18, .black)
                            Text(f.advice(area)).song(17, .regular, relativeTo: .callout).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Seal(text: f.grade(area).seal)
                            .modifier(Stamp(isDown: stamped > area.rawValue + 1, tilt: [3, -4, 2, -2][area.rawValue]))
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            PrintRule(ink: .cinnabar)

            VStack(alignment: .leading, spacing: 12) {
                row(t("为什么", "Why"), t("今天天干\(a.lunar.dayGan)是你的\(f.god)；日支\(a.lunar.dayZhi)与你的生肖\(f.relation.zh)。\(f.relation.advice)",
                                       "\(sayStem(a.lunar.dayGan)) is the element of the day. It is your star of \(f.godEnglish). The day and your sign, the \(say(Zodiac.animals[birth.zodiacIndex])): \(f.relation.en.lowercased()). \(f.relation.advice)"))
                row(t("幸运色", "Colour")) {
                    HStack(spacing: 10) {
                        Circle().fill(swatch(f.helpful)).stroke(Color.cinnabar, lineWidth: 1).frame(width: 22, height: 22)
                        Text(t(f.helpful.color.zh, f.helpful.color.en)).song(17)
                    }
                }
                row(t("幸运数字", "Numbers"), f.helpful.numbers.map(String.init).joined(separator: "  "))
                row(t("财神方位", "Wealth"), say(a.lunar.dayPositionCaiDesc))
                row(t("贵人生肖", "Helpers"), f.helpers.map { say(Zodiac.animals[$0]) }.joined(separator: t("  ", ", ")))
                row(t("你的吉时", "Your hours"), f.bestHours.isEmpty ? t("今天没有特别合适的时辰", "No hour stands out today") : f.bestHours.map { t("\($0.zhi) \($0.range)", $0.range) }.joined(separator: "\n"))
            }
        }
        .foregroundStyle(Color.cinnabar)
        .sheet(.talisman, rule: .cinnabar)
        .sensoryFeedback(.impact(weight: .heavy), trigger: stamped) { _, new in new > 0 && !reduceMotion }
        .task {
            if stamped > 0 { return }  // the seals are dry: a second visit does not stamp again
            if reduceMotion { stamped = 5; return }
            try? await Task.sleep(for: .milliseconds(250))
            for _ in 0..<5 {
                withAnimation(.spring(duration: 0.24, bounce: 0.18)) { stamped += 1 }
                Sound.stamp.play()
                try? await Task.sleep(for: .milliseconds(170))
                if Task.isCancelled { stamped = 5; return }
            }
        }
    }

    private func row(_ name: String, @ViewBuilder value: () -> some View) -> some View {
        ColumnRow(width: isChinese ? 64 : 84) { Text(name).song(16, .regular, relativeTo: .subheadline) } content: { value() }
            .accessibilityElement(children: .combine)
    }
    private func row(_ name: String, _ value: String) -> some View {
        row(name) { Text(value).song(17, .regular).fixedSize(horizontal: false, vertical: true) }
    }
    private func swatch(_ e: Element) -> Color {
        [Color(red: 0.18, green: 0.55, blue: 0.40), Color(red: 0.80, green: 0.16, blue: 0.12), Color(red: 0.76, green: 0.55, blue: 0.20),
         Color(red: 0.97, green: 0.97, blue: 0.95), Color(red: 0.12, green: 0.13, blue: 0.17)][e.rawValue]
    }
}

/// The twelve branches in a ring. Lines show which signs today's branch joins and which one it clashes with.
private struct ZodiacSheet: View {
    let day: Day
    let mine: Int?

    var body: some View {
        let branch = Zodiac.branches.firstIndex(of: Almanac.of(day).lunar.dayZhi) ?? 0
        let six = (0..<12).first { Relation(branch, $0) == .sixHarmony } ?? 0
        let three = (0..<12).filter { Relation(branch, $0) == .threeHarmony }
        let clash = (branch + 6) % 12
        VStack(alignment: .leading, spacing: 14) {
            Text(t("今天是\(Zodiac.branches[branch])日，属\(Zodiac.animals[branch])", "Today is \(branch == 1 ? "an" : "a") \(say(Zodiac.animals[branch])) day"))
                .song(24, isChinese ? .brush : .black, relativeTo: .title2)

            // A compass plate (罗盘): one field for each sign, and the relations of today inside the ring.
            GeometryReader { g in
                let r = g.size.width / 2, inner = r - 66, middle = CGPoint(x: r, y: r)
                let at = { (i: Double, radius: Double) in CGPoint(x: r + sin(i * .pi / 6) * radius, y: r - cos(i * .pi / 6) * radius) }
                let circle = { (radius: Double) in Path(ellipseIn: CGRect(x: r - radius, y: r - radius, width: radius * 2, height: radius * 2)) }
                Path { p in
                    p.addArc(center: middle, radius: r - 5, startAngle: .degrees(Double(branch) * 30 - 105), endAngle: .degrees(Double(branch) * 30 - 75), clockwise: false)
                    p.addArc(center: middle, radius: inner + 4, startAngle: .degrees(Double(branch) * 30 - 75), endAngle: .degrees(Double(branch) * 30 - 105), clockwise: true)
                }
                .fill(Color.inkBlack)
                Group {
                    circle(r - 1).stroke(lineWidth: 2)
                    circle(r - 5).stroke(lineWidth: 0.6)
                    circle(inner + 4).stroke(lineWidth: 0.6)
                    circle(inner).stroke(lineWidth: 2)
                    Path { p in for i in 0..<12 { p.addLines([at(Double(i) + 0.5, inner + 4), at(Double(i) + 0.5, r - 5)]) } }.stroke(lineWidth: 0.6)
                }
                .foregroundStyle(Color.inkBlack)
                Path { p in p.addLines(([branch] + three + [branch]).map { at(Double($0), inner - 5) }) }.stroke(Color.inkGreen, lineWidth: 2)
                Path { p in p.addLines([at(Double(branch), inner - 5), at(Double(six), inner - 5)]) }.stroke(Color.inkBlue, lineWidth: 2)
                Path { p in p.addLines([at(Double(branch), inner - 5), at(Double(clash), inner - 5)]) }.stroke(Color.inkRed, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                ForEach(0..<12, id: \.self) { i in
                    let color: Color = i == branch ? .inkBlack : i == clash ? .inkRed : i == six ? .inkBlue : three.contains(i) ? .inkGreen : .inkSoft
                    if color != .inkSoft { Circle().fill(color).frame(width: 9, height: 9).position(at(Double(i), inner - 5)) }
                    VStack(spacing: -1) {
                        Text(say(Zodiac.animals[i])).font(isChinese ? .printed(25, .brush) : .printed(14)).fixedSize()
                        if isChinese { Text(Zodiac.branches[i]).font(.printed(13, .regular)) }
                    }
                    .foregroundStyle(i == branch ? Color.paper : color)
                    .frame(width: 64, height: 64)
                    .overlay { if i == mine { BrushCircle().fill(i == branch ? Color.straw : .inkRed).padding(1) } }
                    .position(at(Double(i), r - 33))
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                key(t("六合", "Six Harmony"), names([six]), .inkBlue)
                key(t("三合", "Three Harmony"), names(three), .inkGreen)
                key(t("相冲", "Clash"), names([clash]), .inkRed)
            }
            if mine != nil { Text(t("红圈是你的生肖。", "The red circle marks your sign.")).note().foregroundStyle(Color.inkSoft) }
        }
        .sheet()
    }

    private func names(_ list: [Int]) -> String { list.map { say(Zodiac.animals[$0]) }.joined(separator: t("  ", ", ")) }
    private func key(_ name: String, _ value: String, _ color: Color) -> some View {
        LabeledContent { Text(value).song(17).foregroundStyle(color) } label: { Text(name).foregroundStyle(color) }
            .accessibilityElement(children: .combine)
    }
}
