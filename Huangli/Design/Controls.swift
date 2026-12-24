import SwiftUI

// One rule for each control, so that the whole app reads as one almanac:
// a roller picks a number, a brush circle picks a word or a date, a stamp turns something on.

// MARK: Roller

/// Numbers on a paper roll behind a window, as on an old desk calendar.
struct Roller: View {
    let name: String
    let values: ClosedRange<Int>
    @Binding var value: Int
    var font = Font.numeral(29)
    var text: (Int) -> String = { "\($0)" }
    private static let row: CGFloat = 46, window: CGFloat = 104
    /// A finger moves the roll, or the roll still runs from it. The page can move the roll too, and that must not change the value.
    @State private var isRolling = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(values, id: \.self) { v in
                    Text(text(v))
                        .font(font)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity)
                        .frame(height: Self.row)
                        .visualEffect { [row = Self.row] content, g in
                            // The scroll view's space starts below its margin, so the middle of the window is half a row down.
                            let away = g.frame(in: .scrollView).midY / row - 0.5
                            return content
                                .rotation3DEffect(.degrees(max(-80, min(80, away * -42))), axis: (1, 0, 0), perspective: 0.3)
                                .opacity(1 - min(0.65, abs(away) * 0.6))
                        }
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: Binding { value } set: { if isRolling, let v = $0, v != value { value = v } }, anchor: .top)
        .onScrollPhaseChange { _, phase in isRolling = phase == .tracking || phase == .interacting || phase == .decelerating }
        .contentMargins(.vertical, (Self.window - Self.row) / 2, for: .scrollContent)
        .frame(height: Self.window)
        .foregroundStyle(Color.inkBlack)
        .background { Rectangle().paper(.paper) }
        .overlay {
            // The roll curves away from the window at the top and at the bottom.
            LinearGradient(stops: [.init(color: .stain.opacity(0.42), location: 0), .init(color: .clear, location: 0.34),
                                   .init(color: .clear, location: 0.66), .init(color: .stain.opacity(0.34), location: 1)], startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
        }
        .clipShape(.rect)
        .overlay { WindowFrame() }
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(text(value))
        .accessibilityAdjustableAction { direction in
            let next = value + (direction == .increment ? 1 : -1)
            if values.contains(next) { value = next }
        }
    }
}

/// The printed border of the window.
private struct WindowFrame: View {
    var body: some View {
        ZStack {
            Rectangle().strokeBorder(Color.inkBlack, lineWidth: 1.2)
            Rectangle().strokeBorder(Color.inkBlack, lineWidth: 0.5).padding(3)
        }
        .allowsHitTesting(false)
    }
}

/// A roller with its name above it and its pillar of the birth chart below it.
struct NamedRoller: View {
    let name: String
    let values: ClosedRange<Int>
    @Binding var value: Int
    var under: String?
    var isShut = false
    var text: (Int) -> String = { "\($0)" }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            Text(name).song(15).lineLimit(1).minimumScaleFactor(0.7).accessibilityHidden(true)
            Roller(name: name, values: values, value: $value, text: text)
                .overlay(alignment: .top) {
                    // A slip of the same red paper covers the window when the time is not known.
                    Color.redPaper.mix(with: .black, by: 0.32)
                        .overlay { Text(verbatim: "?").font(.numeral(29)).opacity(0.6) }
                        .overlay { WindowFrame() }
                        .scaleEffect(y: isShut ? 1 : 0, anchor: .top)
                }
                .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: isShut)
                .allowsHitTesting(!isShut)
                .accessibilityHidden(isShut)
            if let under {
                // Two characters, or the two words of "Fire Horse", one above the other.
                let parts = isChinese ? under.map(String.init) : sayPillar(under).split(separator: " ").map(String.init)
                VStack(spacing: 0) { ForEach(parts.enumerated(), id: \.offset) { Text($0.element) } }
                    .song(isChinese ? 27 : 15, .black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(sayPillar(under))
                    .accessibilityHidden(isShut)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .frame(maxWidth: .infinity)
    }
}

/// Year, month and day, for use in an HStack. The rollers only hold dates that exist inside the range.
struct DateRollers: View {
    @Binding var day: Day
    let range: ClosedRange<Day>
    var under: [String] = []
    /// The day of the month that the user chose. It comes back after a roll past a shorter month.
    @State private var wanted: Int?

    var body: some View {
        let (y, m, d) = day.ymd
        let (first, last) = (range.lowerBound.ymd, range.upperBound.ymd)
        let months = (y == first.year ? first.month : 1)...(y == last.year ? last.month : 12)
        let days = Month(day).days.filter(range.contains)
        NamedRoller(name: t("年", "Year"), values: first.year...last.year,
                    value: Binding { y } set: { day = .nearest($0, m, wanted ?? d, in: range) }, under: under.first)
            .frame(minWidth: 80)
        NamedRoller(name: t("月", "Month"), values: months,
                    value: Binding { m } set: { day = .nearest(y, $0, wanted ?? d, in: range) }, under: under.dropFirst().first)
        NamedRoller(name: t("日", "Day"), values: (days.first?.day ?? 1)...(days.last?.day ?? 31),
                    value: Binding { d } set: { wanted = $0; day = .nearest(y, m, $0, in: range) }, under: under.dropFirst(2).first)
    }
}

// MARK: Red card

/// 红绫: a card of red silk with a thin border, for wedding cards and for 庚帖.
struct RedPaperFace: View {
    var body: some View {
        Silk(color: .redPaper, deep: .redPaper.mix(with: .black, by: 0.34))
            .overlay { PageFrame(ink: .straw.opacity(0.75)).padding(10) }
            .accessibilityHidden(true)
    }
}

extension View {
    func redCard() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(28)
            .foregroundStyle(Color.straw)
            .background {
                Rectangle().fill(Color.redPaper).liesOnBoard()
                RedPaperFace()
            }
    }
}

/// The one main action of a page: a block of solid ink with the words cut out of it.
struct LabelButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .song(21, .brush)
            .foregroundStyle(Color.paper)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                Rectangle().fill(Color.inkBlack).shadow(color: .black.opacity(configuration.isPressed ? 0.15 : 0.35), radius: configuration.isPressed ? 1 : 6, y: configuration.isPressed ? 0 : 3)
                Rectangle().strokeBorder(Color.paper.opacity(0.6), lineWidth: 0.6).padding(4)
            }
            .contentShape(.rect)
            .offset(y: configuration.isPressed ? 1.5 : 0)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: Brush circle

/// A circle drawn by hand with a brush, as people mark a good date on the almanac. The stroke starts wet and ends dry.
nonisolated struct BrushCircle: Shape {
    var drawn = 1.0
    var animatableData: Double {
        get { drawn }
        set { drawn = newValue }
    }

    func path(in r: CGRect) -> Path {
        let steps = Int(64 * drawn)
        guard steps > 1 else { return Path() }
        let thick = 1.6 + min(r.width, r.height) * 0.03
        var outer: [CGPoint] = [], inner: [CGPoint] = []
        for i in 0...steps {
            let t = Double(i) / 64
            let angle = -2.3 + t * 2 * .pi * 1.08
            let drift = 0.90 + 0.09 * t + 0.02 * sin(angle * 2)
            let half = thick * (0.3 + 0.7 * sin(.pi * (0.12 + t * 0.82))) / 2
            for side in [half, -half] {
                let p = CGPoint(x: r.midX + cos(angle) * (r.width / 2 * drift + side), y: r.midY + sin(angle) * (r.height / 2 * drift + side))
                if side > 0 { outer.append(p) } else { inner.append(p) }
            }
        }
        var p = Path()
        p.addLines(outer + inner.reversed())
        p.closeSubpath()
        return p
    }
}

/// One of several printed words. The brush circle marks the choice.
struct Choice<Value: Hashable>: View {
    struct Option { let value: Value, zh: String, en: String }
    let options: [Option]
    @Binding var selection: Value
    var brush = Color.inkRed
    @ScaledMetric var cell: CGFloat = isChinese ? 76 : 92
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: cell), spacing: 4)], spacing: 4) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button { selection = option.value } label: {
                    Text(t(option.zh, option.en)).song(isChinese ? 19 : 16, isChinese ? .black : .bold)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .padding(.vertical, typeSize.isAccessibilitySize ? 18 : 0)  // the circle must go around tall text
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .overlay { BrushCircle(drawn: isOn ? 1 : 0).fill(brush).opacity(isOn ? 1 : 0) }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.38), value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: Stamp

/// A seal that comes down on the paper.
struct Stamp: ViewModifier {
    let isDown: Bool
    let tilt: Double
    func body(content: Content) -> some View {
        content.scaleEffect(isDown ? 1 : 2.1).opacity(isDown ? 1 : 0).rotationEffect(.degrees(isDown ? tilt : tilt * 3))
    }
}

/// On is a stamp in the box. Off is the empty box.
struct StampToggle: ToggleStyle {
    let mark: String
    var ink = Color.sealRed
    var paper = Color.sealText

    func makeBody(configuration: Configuration) -> some View { Face(style: self, configuration: configuration) }

    private struct Face: View {
        let style: StampToggle
        let configuration: Configuration
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Button { configuration.isOn.toggle() } label: {
                HStack(spacing: 14) {
                    configuration.label.multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 5)
                        .strokeBorder(style.ink.opacity(0.75), style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                        .opacity(configuration.isOn ? 0 : 1)
                        .overlay { Seal(text: style.mark, size: 40, ink: style.ink, paper: style.paper).modifier(Stamp(isDown: configuration.isOn, tilt: -5)) }
                        .frame(width: 40, height: 40)
                }
                .frame(minHeight: 50)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .animation(reduceMotion ? nil : .spring(duration: 0.24, bounce: 0.18), value: configuration.isOn)
            .sensoryFeedback(trigger: configuration.isOn) { _, isOn in isOn ? .impact(weight: .heavy) : .impact(weight: .light) }
            .onChange(of: configuration.isOn) { if configuration.isOn { Sound.stamp.play() } }
            .accessibilityRepresentation { Toggle(configuration).toggleStyle(.switch) }
        }
    }
}

/// Paper that hangs swings from its upper edge.
struct LeafPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .rotation3DEffect(.degrees(configuration.isPressed ? 14 : 0), axis: (1, 0, 0), anchor: .top, perspective: 0.5)
            .animation(.spring(duration: 0.3, bounce: 0.35), value: configuration.isPressed)
    }
}
