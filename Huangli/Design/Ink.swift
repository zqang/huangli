import CoreText
import SwiftUI

/// 宋体, the face of printed Chinese, and 楷体, the hand in which Qing printers cut their finest blocks.
/// iOS ships them as system fonts that it fetches on first use, so with no network the first start has the system face for Chinese.
@Observable final class PrintFont {
    static let shared = PrintFont()
    private(set) var ready: Set<Weight> = []
    /// The cloth covers the page until the faces are ready, but for one second at most.
    private(set) var isSettled = false

    enum Weight: String, CaseIterable {
        case regular = "STSongti-SC-Regular", bold = "STSongti-SC-Bold", black = "STSongti-SC-Black"
        /// For names and for the large day.
        case brush = "STKaitiSC-Bold"
        var latin: String { self == .regular ? "Baskerville" : "Baskerville-SemiBold" }
    }

    func load() {
        let wanted = Weight.allCases.map {
            CTFontDescriptorCreateWithAttributes([kCTFontNameAttribute: $0.rawValue] as CFDictionary)
        } as CFArray
        CTFontDescriptorMatchFontDescriptorsWithProgressHandler(wanted, nil, Self.progress)
        Task {
            try? await Task.sleep(for: .seconds(1))
            isSettled = true
        }
    }

    private nonisolated static let progress: @Sendable (CTFontDescriptorMatchingState, CFDictionary) -> Bool = { state, _ in
        if state == .didFinish || state == .didFailWithError {
            Task { @MainActor in
                shared.ready = Set(Weight.allCases.filter { CTFontCopyPostScriptName(CTFontCreateWithName($0.rawValue as CFString, 12, nil)) as String == $0.rawValue })
                shared.isSettled = true
            }
        }
        return true
    }
}

extension View {
    /// Print type that grows with the user's text size.
    func song(_ size: CGFloat, _ weight: PrintFont.Weight = .bold, relativeTo style: Font.TextStyle = .body) -> some View {
        modifier(ScaledPrint(size: ScaledMetric(wrappedValue: size, relativeTo: style), weight: weight))
    }
}

private struct ScaledPrint: ViewModifier {
    @ScaledMetric var size: CGFloat
    let weight: PrintFont.Weight
    init(size: ScaledMetric<CGFloat>, weight: PrintFont.Weight) {
        _size = size
        self.weight = weight
    }
    func body(content: Content) -> some View { content.font(.printed(size, weight)) }
}

extension Font {
    /// Text on the front of a leaf, which is laid out like print. The back of the leaf has the same facts in scalable text.
    static func printed(_ size: CGFloat, _ weight: PrintFont.Weight = .bold) -> Font {
        // 宋体 has poor Latin letters, so Baskerville sets those and 宋体 fills in every Chinese character.
        let han = [weight, .black].filter(PrintFont.shared.ready.contains).map { CTFontDescriptorCreateWithNameAndSize($0.rawValue as CFString, size) }
        let mixed = CTFontDescriptorCreateWithAttributes([kCTFontNameAttribute: weight.latin, kCTFontCascadeListAttribute: han] as CFDictionary)
        return Font(CTFontCreateWithFontDescriptor(mixed, size, nil))
    }
    static func numeral(_ size: CGFloat) -> Font { .custom("Baskerville-SemiBold", fixedSize: size) }
}

/// Old almanacs have two inks: red for Sundays and holidays, black for all other days.
func inkColor(_ day: Day, _ regions: Set<Region>) -> Color {
    let festive = ["春节", "除夕"].contains(Almanac.of(day).festivals.first ?? "")
    if day.weekday == 0 || festive || Holiday.on(day, in: regions).contains(where: { $0.kind != .work }) { return .inkRed }
    return .inkBlack
}

/// A sheet torn off along its top edge.
nonisolated struct TornSheet: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        var x = r.minX, i = 0.0
        while x < r.maxX {
            let bite = abs(sin(i * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
            p.addLine(to: CGPoint(x: x, y: r.minY + bite * 2.4))
            x += 4 + bite * 3
            i += 1
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + 2))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

extension View {
    /// A leaf of an old book, with its printed border. The upper margin is the larger one, as printers made it.
    func sheet(_ paper: Color = .paper, rule: Color = .rule) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.top, 46)
            .padding(.bottom, 36)
            .background {
                TornSheet().fill(paper).liesOnBoard()
                TornSheet().paper(paper)
                PageFrame(ink: rule).padding(.horizontal, 11).padding(.top, 25).padding(.bottom, 14)
            }
            .overlay { TornSheet().worn() }
    }

    /// Something that does not come out from under the thread starts below it.
    func belowRail() -> some View { padding(.top, 28) }

    /// Small print: glosses, notes and captions.
    func note() -> some View { song(15, .regular, relativeTo: .footnote) }
}

/// A narrow first column with its content beside it. With very large text the two stack, so no word breaks in the narrow column.
struct ColumnRow<Lead: View, Content: View>: View {
    let width: CGFloat
    @ViewBuilder var lead: Lead
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        let stacks = typeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        layout {
            lead.frame(width: stacks ? nil : width, alignment: .leading)
            content
        }
    }
}

/// A name seal, cut so that the characters stay paper-coloured. An English seal has one short word.
struct Seal: View {
    let text: String
    var size: CGFloat = 46
    var ink = Color.sealRed
    var paper = Color.sealText
    var body: some View {
        Text(text)
            .font(.printed(size * (text.count == 1 ? 0.58 : isChinese ? 0.40 : 0.30), .black))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(paper)
            .padding(.horizontal, size * 0.09)
            .frame(width: size, height: size)
            .background { RoundedRectangle(cornerRadius: size * 0.12).fill(.sealPaste(ink)) }
            .overlay { RoundedRectangle(cornerRadius: size * 0.07).strokeBorder(paper, lineWidth: 1).padding(size * 0.06) }
    }
}

/// Characters from top to bottom, as in an old book.
struct Vertical: View {
    let text: String
    var size: CGFloat = 17
    var weight = PrintFont.Weight.bold
    init(_ text: String, size: CGFloat = 17, _ weight: PrintFont.Weight = .bold) { self.text = text; self.size = size; self.weight = weight }
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(text).enumerated(), id: \.offset) { Text(String($0.element)).fixedSize().frame(width: size, height: size * 1.1) }
        }
        .font(.printed(size, weight))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// How much larger the text is than at the normal text size. A ScaledMetric is rounded to pixels, so 1 is too small to scale.
@propertyWrapper struct TypeScale: DynamicProperty {
    @ScaledMetric private var percent = 100.0
    var wrappedValue: Double { percent / 100 }
}
