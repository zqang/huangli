import SwiftUI

/// The words of a place: in red ink on a paper slip, or in pale ink on the silk.
struct Slip: View {
    let zh: String, en: String
    var ink = Color.inkBlack

    var body: some View {
        VStack(spacing: isChinese ? -1 : 0) {
            if isChinese {
                ForEach(Array(zh).enumerated(), id: \.offset) { Text(String($0.element)).font(.printed(18, .brush)) }
            } else {
                Text(en).font(.printed(16)).fixedSize()
            }
        }
        .padding(.top, isChinese ? 3 : 14)
        .foregroundStyle(ink)
        .frame(minWidth: 34)
    }

    /// The slip itself, for behind the words.
    struct Face: View {
        /// The left edge is cut to a point: this slip goes back.
        var pointsBack = false
        var body: some View {
            let shape = SlipShape(pointsBack: pointsBack)
            shape.fill(Color.paper)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 1)
                .overlay { shape.worn() }
        }
    }
}

/// A strip of paper. The slip that goes back is cut to a point.
nonisolated struct SlipShape: Shape {
    var pointsBack = false
    func path(in r: CGRect) -> Path {
        let cut = 1.5
        var p = Path()
        let left = pointsBack
            ? [CGPoint(x: r.minX + 12, y: r.maxY), CGPoint(x: r.minX, y: r.minY + r.height * 0.42), CGPoint(x: r.minX + 12, y: r.minY)]
            : [CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.minX, y: r.minY + cut), CGPoint(x: r.minX + cut, y: r.minY)]
        p.addLines(left + [CGPoint(x: r.maxX - cut, y: r.minY), CGPoint(x: r.maxX, y: r.minY + cut), CGPoint(x: r.maxX, y: r.maxY)])
        p.closeSubpath()
        return p
    }
}

/// A slip on the upper rail.
struct SlipButton: View {
    let zh: String, en: String
    var pointsBack = false
    /// What VoiceOver says when the word on the slip is not enough.
    var spoken: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Slip(zh: zh, en: en)
                .padding(.leading, pointsBack ? 18 : 11).padding(.trailing, 11)
                .frame(minWidth: 46, minHeight: 54, alignment: .top)
                .background { Slip.Face(pointsBack: pointsBack) }
                .contentShape(.rect)
        }
        .buttonStyle(SlipPress())
        .accessibilityShowsLargeContentViewer { Text(t(zh, en)) }
        .accessibilityLabel(spoken ?? t(zh, en))
    }
}

/// A finger pulls the slip up a little.
struct SlipPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.offset(y: configuration.isPressed ? -3 : 0).animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}

extension EnvironmentValues {
    @Entry var showsSettings: Binding<Bool> = .constant(false)
}

/// The top of every screen: its name on the title label of the book (题签), its slips, and the thread that holds the leaves.
struct Header<Slips: View>: View {
    let zh: String, en: String
    var back: Screen?
    @ViewBuilder var slips: Slips
    @Environment(\.dismiss) private var dismiss
    @Environment(\.showsSettings) private var showsSettings

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 8) {
                if let back {
                    SlipButton(zh: back.zh, en: back.en, pointsBack: true, spoken: t("返回\(back.zh)", "Back to \(back.en)")) { dismiss() }
                }
                Text(t(zh, en)).song(isChinese ? 25 : 19, isChinese ? .brush : .black, relativeTo: .title2)
                .foregroundStyle(Color.inkBlack)
                .lineLimit(isChinese ? 1 : 2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 14)
                .padding(.vertical, isChinese ? 10 : 5)
                .frame(minHeight: 50)
                .background {
                    Rectangle().fill(Color.paper).shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                    Rectangle().strokeBorder(Color.inkBlack, lineWidth: 1).padding(3)
                    Rectangle().strokeBorder(Color.inkBlack, lineWidth: 0.5).padding(5.4)
                }
                .overlay { Rectangle().worn() }
                .padding(.bottom, 11)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(t(zh, en))
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                slips
                if back == nil { SlipButton(zh: "设置", en: "Settings") { showsSettings.wrappedValue = true } }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.horizontal, 20)
            .frame(minHeight: 62, alignment: .bottom)
            // A slip comes up from behind the thread, so nothing shows below it.
            .mask(alignment: .bottom) { Rectangle().padding(.top, -20) }
            .padding(.bottom, -4)
            Stitching()
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) { if back != nil { dismiss() } }
    }
}

extension Header where Slips == EmptyView {
    init(zh: String, en: String, back: Screen? = nil) { self.init(zh: zh, en: en, back: back) { EmptyView() } }
}

/// 线装: the edge of the cover, sewn with a double silk thread. The leaves come out from under it.
struct Stitching: View {
    var height: CGFloat = 18
    var body: some View {
        Canvas { context, size in
            let y = size.height * 0.66, inset = 16.0, count = max(2, Int((size.width / 74).rounded()))
            let step = (size.width - inset * 2) / Double(count)
            var seam = Path()
            for i in 0...count {
                let x = inset + Double(i) * step
                // Around the edge of the book at each hole, and along the seam from hole to hole.
                seam.move(to: CGPoint(x: x, y: -1))
                seam.addLine(to: CGPoint(x: x, y: y))
                if i < count { seam.addLine(to: CGPoint(x: x + step, y: y)) }
            }
            var under = context
            under.translateBy(x: 0.5, y: 1.5)
            under.stroke(seam, with: .color(.black.opacity(0.45)), lineWidth: 2.6)
            for side in [-0.9, 0.9] {
                var strand = context
                strand.translateBy(x: side, y: side)
                strand.stroke(seam, with: .color(.straw.mix(with: .stain, by: 0.12)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            }
        }
        .frame(height: height)
        .background { Color.boardDeep.colorEffect(ShaderLibrary.silk(.color(.boardDeep.mix(with: .black, by: 0.35)))) }
        .shadow(color: .black.opacity(0.5), radius: 3, y: 2)
        .accessibilityHidden(true)
    }
}

/// Leaves of paper on the silk of the cover. Every screen except the tear-off page uses it.
struct Board<Slips: View, Content: View>: View {
    let zh: String, en: String
    var back: Screen?
    /// When this changes, the first sheet is a different one, and the board goes back to it.
    var firstSheet = false
    @ViewBuilder var slips: Slips
    @ViewBuilder var content: Content
    @State private var position = ScrollPosition(edge: .top)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Header(zh: zh, en: en, back: back) { slips }.zIndex(1)
            ScrollView {
                VStack(spacing: 18) { content }
                    .song(17, .regular)
                    .padding(.horizontal, 16)
                    .padding(.top, 2)
                    .padding(.bottom, 16)
            }
            .scrollPosition($position)
            .onChange(of: firstSheet) { withAnimation(reduceMotion ? nil : .smooth(duration: 0.5)) { position.scrollTo(edge: .top) } }
            .padding(.top, -12)  // the first sheet comes out from under the thread
        }
        .background { Silk().ignoresSafeArea() }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .foregroundStyle(Color.inkBlack)
    }
}

extension Board where Slips == EmptyView {
    init(zh: String, en: String, back: Screen? = nil, @ViewBuilder content: () -> Content) {
        self.init(zh: zh, en: en, back: back, slips: { EmptyView() }, content: content)
    }
}
