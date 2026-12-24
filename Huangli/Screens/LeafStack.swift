import SwiftUI

/// The pad. Pull a leaf up to tear it off, pull down to put yesterday back, tap to turn the leaf over.
struct LeafStack: View {
    @Binding var day: Day

    @State private var size = CGSize.zero
    @State private var pull = Self.rest
    @State private var slip = CGSize.zero
    @State private var spin = 0.0
    @State private var rippedAt: CGSize?
    @State private var comeback: Double?
    @State private var isTurned = false
    @State private var isBusy = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The corner stays a little lifted, to show that the page can be torn.
    private static let rest = CGSize(width: -40, height: -34)

    var body: some View {
        ZStack {
            PadEdges(day: day)
            LeafFront(day: day + 1)
                .accessibilityHidden(true)
                .opacity(day < Day.last ? 1 : 0)
            LeafFront(day: day)
                .modifier(Curl(pull, size: size, paper: .paperBack))
                .overlay { if rippedAt != nil { Rectangle().worn() } }
                .rotationEffect(.degrees(spin), anchor: .top)
                .offset(slip)
                .modifier(Turn(degrees: isTurned ? 180 : 0, isBack: false))
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(t("上下轻扫换日，轻点两下看背面", "Swipe up or down to change the day. Double-tap for the back of the leaf."))
                .accessibilityAdjustableAction { $0 == .increment ? tearOff() : putBack() }
                .accessibilityAction { turn() }
                .zIndex(1)
            LeafBack(day: day, turnBack: turn)
                .modifier(Turn(degrees: isTurned ? 180 : 0, isBack: true))
                .zIndex(1)
            if let comeback {
                LeafFront(day: day + -1)
                    .modifier(Curl(comebackPull(comeback), size: size, paper: .paperBack))
                    .accessibilityHidden(true)
                    .zIndex(1)
            }
            // The wear of the paper lies still on top of the pad. Inside the leaf, the curl would draw it again for each
            // frame, and that made it drop to seven frames per second.
            // A torn leaf takes its own wear with it, and then this layer is under it.
            Rectangle().worn().zIndex(rippedAt == nil ? 2 : 0)
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .contentShape(.rect)
        .onTapGesture { if !isTurned { turn() } }
        .gesture(drag, isEnabled: !isTurned && !isBusy)
        .sensoryFeedback(.impact(weight: .heavy), trigger: rippedAt != nil) { _, ripped in ripped }
        .sensoryFeedback(.selection, trigger: isTurned)
        .onChange(of: day) { isTurned = false }
        .zIndex(rippedAt == nil ? 0 : 2)  // a torn leaf is off the thread and passes in front of it
    }

    private var ripDistance: CGFloat { max(180, size.height * 0.42) }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                let move = value.translation
                if comeback != nil || (rippedAt == nil && pull == Self.rest && move.height > abs(move.width)) {
                    guard day > Day.first else { return }
                    comeback = min(1, max(0, move.height / (size.height * 0.6)))
                } else if let rippedAt {
                    slip = CGSize(width: move.width - rippedAt.width, height: move.height - rippedAt.height)
                    spin = slip.width / 24
                } else if day < Day.last {
                    pull = CGSize(width: min(-14, Self.rest.width + move.width), height: min(-14, Self.rest.height + move.height))
                    if hypot(pull.width, pull.height) > ripDistance {
                        rippedAt = move
                        Sound.tear.play()
                    }
                }
            }
            .onEnded { value in
                if let comeback {
                    finishComeback(comeback > 0.3 || value.predictedEndTranslation.height > size.height * 0.5)
                } else if rippedAt != nil {
                    fall(toward: value.velocity)
                } else {
                    let end = value.predictedEndTranslation
                    if hypot(min(0, end.width), min(0, end.height)) > ripDistance { tearOff() } else { settle() }
                }
            }
    }

    private func settle() {
        withAnimation(.spring(duration: 0.45, bounce: 0.25)) { pull = Self.rest }
    }

    /// Tears without a finger: for a quick flick and for VoiceOver.
    private func tearOff() {
        guard !isBusy, day < Day.last else { return }
        if reduceMotion { swap(to: day + 1); return }
        isBusy = true
        Sound.tear.play()
        withAnimation(.easeOut(duration: 0.2)) {
            pull = CGSize(width: -size.width * 0.35, height: -ripDistance)
        } completion: {
            rippedAt = .zero
            fall(toward: CGSize(width: -200, height: -200))
        }
    }

    /// The torn leaf drops off the wall, and the next one is on top.
    private func fall(toward velocity: CGSize) {
        if reduceMotion { swap(to: day + 1); return }
        isBusy = true
        withAnimation(.easeIn(duration: 0.42)) {
            slip.height += size.height * 1.7
            slip.width += max(-160, min(160, velocity.width * 0.15))
            spin += velocity.width < 0 ? -22 : 22
        } completion: {
            day = day + 1
            rippedAt = nil
            slip = .zero
            spin = 0
            pull = .zero
            isBusy = false
            settle()
        }
    }

    /// Reduce Motion: the paper lies flat at once and only the print fades.
    private func swap(to next: Day) {
        pull = Self.rest
        rippedAt = nil
        slip = .zero
        spin = 0
        comeback = nil
        withAnimation(.easeInOut(duration: 0.2)) { day = next }
    }

    private func putBack() {
        guard !isBusy, day > Day.first else { return }
        comeback = 0
        finishComeback(true)
    }

    private func finishComeback(_ commits: Bool) {
        if reduceMotion { swap(to: commits ? day + -1 : day); return }
        isBusy = true
        withAnimation(.easeOut(duration: commits ? 0.5 : 0.25)) { comeback = commits ? 1 : 0 } completion: {
            if commits { day = day + -1 }
            comeback = nil
            isBusy = false
        }
    }

    /// 0 is rolled up past the top of the pad, 1 is back in place.
    private func comebackPull(_ progress: Double) -> CGSize {
        let away = CGSize(width: -size.width * 0.5, height: -size.height * 2.3)
        return CGSize(width: away.width + (Self.rest.width - away.width) * progress,
                      height: away.height + (Self.rest.height - away.height) * progress)
    }

    private func turn() {
        guard !isBusy else { return }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.01) : .spring(duration: 0.6, bounce: 0.12)) { isTurned.toggle() }
    }
}

/// The edges of the leaves below. The pad gets thinner as the year goes by.
private struct PadEdges: View {
    let day: Day
    var body: some View {
        let left = Day(day.year, 12, 31) - day
        let layers = Int((Double(left) / 365 * 7).rounded(.up))
        ZStack {
            Rectangle().fill(Color.paperBack).liesOnBoard()
            ForEach((0..<max(layers, 1)).reversed(), id: \.self) { i in
                Rectangle()
                    .fill(i.isMultiple(of: 2) ? Color.paperBack : Color.paper)
                    .shadow(color: .black.opacity(0.22), radius: 0.5, y: 0.5)
                    .offset(y: CGFloat(i + 1) * 2)
            }
        }
        .accessibilityHidden(true)
    }
}
