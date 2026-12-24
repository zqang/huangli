import SwiftUI

enum Tool: Hashable, CaseIterable { case pickDay, terms, birthday, blocks }

/// 百宝箱: a cabinet of 紫檀 with one drawer for each tool, and a paper label on each drawer.
struct MoreScreen: View {
    let today: Day
    @Binding var path: [Tool]
    let open: (Day) -> Void
    @Namespace private var drawers
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack(path: $path) {
            Board(zh: "百宝箱", en: "More") {
                VStack(spacing: 3) {
                    drawer(.pickDay)
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 3)) : AnyLayout(HStackLayout(spacing: 3))
                    layout {
                        drawer(.terms)
                        drawer(.birthday)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    drawer(.blocks)
                }
                .padding(9)
                .background { Color.woodDeep.colorEffect(ShaderLibrary.wood(.color(.black))).liesOnBoard() }
                .belowRail()
            }
            .navigationDestination(for: Tool.self) { tool in
                Group {
                    switch tool {
                    case .pickDay: PickDayScreen(today: today, open: open)
                    case .terms: TermsScreen(today: today, open: open)
                    case .birthday: ConvertScreen(today: today, open: open)
                    case .blocks: BlocksScreen()
                    }
                }
                .navigationTransition(.zoom(sourceID: tool, in: drawers))
            }
            .background { SilkBehind() }
        }
    }

    private func drawer(_ tool: Tool) -> some View {
        let (zh, en, detail) = label(tool)
        return NavigationLink(value: tool) {
            VStack(spacing: 1) {
                Text(t(zh, en)).song(isChinese ? 28 : 21, isChinese ? .brush : .black, relativeTo: .title2)
                Text(detail).note().foregroundStyle(Color.inkSoft).padding(.top, 2)
            }
            .foregroundStyle(Color.inkBlack)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 10)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                Rectangle().fill(Color.paper).shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                Rectangle().strokeBorder(Color.inkBlack, lineWidth: 0.6).padding(4)
            }
            .overlay { Rectangle().worn() }
            .padding(.top, 18)
            .padding(.horizontal, 16)
            .padding(.bottom, 66)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(t(zh, en)), \(detail)")
        }
        .buttonStyle(DrawerFace())
        .matchedTransitionSource(id: tool, in: drawers)
    }

    private func label(_ tool: Tool) -> (String, String, String) {
        switch tool {
        case .pickDay: ("择吉日", "Lucky days", t("嫁娶、搬家、开业、出行", "For a wedding, a move, an opening or a trip"))
        case .terms: ("节气", "Terms and festivals", Almanac.of(today).nextTerm)
        case .birthday: ("农历生日", "Lunar birthday", t("每年的公历日期", "A lunar date in each solar year"))
        case .blocks: ("掷筊", "Moon blocks", t("想好一件事，再掷", "Ask one question, then throw"))
        }
    }
}

/// The drawer transition shrinks the page. UIKit paints white behind it, so this view paints every controller above it in the colour of the silk.
private struct SilkBehind: UIViewRepresentable {
    final class Painter: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            for responder in sequence(first: self as UIResponder, next: \.next) {
                ((responder as? UIViewController)?.view ?? responder as? UIWindow)?.backgroundColor = UIColor(Color.launch)
            }
        }
    }
    func makeUIView(context: Context) -> Painter { Painter() }
    func updateUIView(_ view: Painter, context: Context) {}
}

/// The front of a drawer with a handle below its label. A press pulls the drawer out and lifts the ring.
private struct DrawerFace: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let isPulled = configuration.isPressed
        configuration.label
            .overlay(alignment: .bottom) { Handle(isLifted: isPulled).padding(.bottom, 13) }
            .background {
                Rosewood()
            }
            // The edges of the board catch the light above and lose it below.
            .overlay { Rectangle().strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.03), .black.opacity(0.5)], startPoint: .top, endPoint: .bottom), lineWidth: 0.8) }
            .compositingGroup()
            .scaleEffect(isPulled ? 1.03 : 1)
            .shadow(color: .black.opacity(0.5), radius: 1.5, y: 1)
            .shadow(color: .black.opacity(isPulled ? 0.6 : 0), radius: 14, y: 12)
            .zIndex(isPulled ? 1 : 0)
            .animation(.spring(duration: 0.25, bounce: 0.3), value: isPulled)
    }
}

/// A ring on a plate in the shape of a crab-apple flower (海棠), in 白铜, the pale copper of fine cabinets.
private struct Handle: View {
    let isLifted: Bool
    private let copper = LinearGradient(colors: [Color(red: 0.83, green: 0.79, blue: 0.69), Color(red: 0.50, green: 0.46, blue: 0.38)], startPoint: .topLeading, endPoint: .bottomTrailing)
    private let bevel = LinearGradient(colors: [.white.opacity(0.4), .clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)

    var body: some View {
        ZStack(alignment: .top) {
            ZStack {
                CrabApple().fill(copper)
                    .overlay { CrabApple().stroke(bevel, lineWidth: 0.75) }
                    .shadow(color: .black.opacity(0.55), radius: 2, y: 2)
                CrabApple().scale(0.78).stroke(Color.black.opacity(0.28), lineWidth: 0.75)
            }
            .frame(width: 32, height: 32)
            Circle().strokeBorder(copper, lineWidth: 2.6)
                .overlay { Circle().strokeBorder(bevel, lineWidth: 0.75) }
                .overlay { Circle().inset(by: 2.4).strokeBorder(Color.black.opacity(0.4), lineWidth: 0.75) }
                .frame(width: 29, height: 29)
                .shadow(color: .black.opacity(0.55), radius: 2, y: 3)
                .rotation3DEffect(.degrees(isLifted ? -62 : 0), axis: (1, 0, 0), anchor: .top, perspective: 0.6)
                .offset(y: 14)
            Circle()
                .fill(copper)
                .frame(width: 8, height: 8)
                .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                .offset(y: 11)
        }
        .accessibilityHidden(true)
    }
}

private nonisolated struct CrabApple: Shape {
    func path(in r: CGRect) -> Path {
        let petal = r.width * 0.29
        var p = Path(CGRect(x: r.midX - petal, y: r.midY - petal, width: petal * 2, height: petal * 2))
        for (dx, dy) in [(0.0, -1.0), (1, 0), (0, 1), (-1, 0)] {
            let c = CGPoint(x: r.midX + dx * (r.width / 2 - petal), y: r.midY + dy * (r.height / 2 - petal))
            p = p.union(Path(ellipseIn: CGRect(x: c.x - petal, y: c.y - petal, width: petal * 2, height: petal * 2)))
        }
        return p
    }
}
