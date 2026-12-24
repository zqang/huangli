import SwiftUI

/// 掷筊: two crescent blocks, each with a flat side and a round side.
struct BlocksScreen: View {
    @State private var angles = [0.0, 180.0]
    @State private var throwCount = 0
    @State private var answer: Answer?
    @State private var isFlying = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Answer {
        case yes, laugh, no
        init(_ flats: Int) { self = flats == 1 ? .yes : flats == 2 ? .laugh : .no }
        var name: String {
            switch self {
            case .yes: t("圣杯", "Yes")
            case .laugh: t("笑杯", "Ask again")
            case .no: t("阴杯", "No")
            }
        }
        var meaning: String {
            switch self {
            case .yes: t("一平一凸。所问可行。", "One flat, one round. The answer is yes.")
            case .laugh: t("两平面朝上。问得不清楚，想好再问。", "Both flat sides up. The question is not clear.")
            case .no: t("两凸面朝上。所问不宜。", "Both round sides up. The answer is no.")
            }
        }
    }

    var body: some View {
        Board(zh: "掷筊", en: "Moon blocks", back: .more) {
            VStack(spacing: 24) {
                HStack(spacing: 34) {
                    ForEach(0..<2, id: \.self) { i in
                        MoonBlock(degrees: angles[i], isMirrored: i == 1)
                            .frame(width: 96, height: 178)
                            .keyframeAnimator(initialValue: CGSize.zero, trigger: throwCount) { view, move in
                                let height = max(0, -move.height)
                                view.compositingGroup()
                                    // The shadow stays on the paper, and it gets softer when the block is higher.
                                    .shadow(color: .black.opacity(0.42 - height / 700), radius: 5 + height / 9, x: 3, y: 7 + height)
                                    .offset(move).rotationEffect(.degrees(move.width * 1.4))
                            } keyframes: { _ in
                                let side: CGFloat = i == 0 ? -1 : 1
                                KeyframeTrack(\.height) {
                                    CubicKeyframe(reduceMotion ? 0 : -190, duration: 0.42)
                                    CubicKeyframe(0, duration: 0.38)
                                    CubicKeyframe(reduceMotion ? 0 : -22, duration: 0.12)
                                    SpringKeyframe(0, duration: 0.25, spring: .bouncy)
                                }
                                KeyframeTrack(\.width) {
                                    CubicKeyframe(reduceMotion ? 0 : side * 18, duration: 0.5)
                                    SpringKeyframe(0, duration: 0.6, spring: .smooth)
                                }
                            }
                    }
                }
                .padding(.top, 150)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)

                VStack(spacing: 6) {
                    Text(answer?.name ?? t("心里想好一件事", "Think of one question")).song(30, .brush, relativeTo: .title)
                    Text(answer?.meaning ?? t("说出姓名和要问的事，然后掷。", "The answer is yes or no. Say your name, ask, then throw."))
                }
                .multilineTextAlignment(.center)
                .frame(minHeight: 96)
                .opacity(isFlying ? 0 : 1)

                Button(t("掷", "Throw"), action: toss)
                    .buttonStyle(LabelButton())
                    .disabled(isFlying)
            }
            .sheet()
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: throwCount)
        .sensoryFeedback(.impact(weight: .heavy), trigger: isFlying) { was, _ in was }
    }

    private func toss() {
        let flat = [Bool.random(), Bool.random()]
        isFlying = true
        throwCount += 1
        Task {
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.2 : 0.8))  // when the blocks touch the table
            Sound.blocks.play()
        }
        withAnimation(.timingCurve(0.2, 0.6, 0.5, 1, duration: reduceMotion ? 0.2 : 0.85)) {
            for i in 0..<2 {
                let turns = reduceMotion ? 0.0 : Double.random(in: 3...5).rounded() * 360
                angles[i] = (angles[i] / 360).rounded(.down) * 360 + turns + (flat[i] ? 0 : 180) + 360
            }
        } completion: {
            answer = Answer(flat.count { $0 })
            withAnimation(.easeOut(duration: 0.2)) { isFlying = false }
        }
    }
}

/// Shows the flat side near 0° and the round side near 180°.
@Animatable private struct MoonBlock: View {
    var degrees: Double
    @AnimatableIgnored var isMirrored = false

    var body: some View {
        GeometryReader { g in
            Crescent().fill(ShaderLibrary.moonBlock(.float2(g.size), .float(degrees * .pi / 180), .float(isMirrored ? -1 : 1)))
        }
        .scaleEffect(x: isMirrored ? -1 : 1)
        .rotation3DEffect(.degrees(degrees), axis: (1, 0.15, 0), perspective: 0.4)
    }
}

private nonisolated struct Crescent: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.maxX * 0.92, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX * 0.92, y: r.maxY), control1: CGPoint(x: r.minX - r.width * 0.32, y: r.height * 0.06), control2: CGPoint(x: r.minX - r.width * 0.32, y: r.height * 0.94))
        p.addCurve(to: CGPoint(x: r.maxX * 0.92, y: r.minY), control1: CGPoint(x: r.width * 0.55, y: r.height * 0.72), control2: CGPoint(x: r.width * 0.55, y: r.height * 0.28))
        p.closeSubpath()
        return p
    }
}
