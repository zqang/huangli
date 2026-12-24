import SwiftUI

enum Screen: CaseIterable {
    case today, month, fortune, more
    var zh: String {
        switch self {
        case .today: "日历"
        case .month: "月历"
        case .fortune: "运势"
        case .more: "百宝"
        }
    }
    var en: String {
        switch self {
        case .today: "Day"
        case .month: "Month"
        case .fortune: "Fortune"
        case .more: "More"
        }
    }
}

/// The four parts of the book, written on the silk. A paper slip comes up behind the name of the open one.
struct SlipBar: View {
    @Binding var screen: Screen
    /// A tap on the slip that is already up goes back to the first page of that screen.
    let goToFirstPage: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) { ForEach(Screen.allCases, id: \.self, content: slip) }
                .padding(.horizontal, 24)
                .frame(height: 58, alignment: .top)
                .clipped()
            Stitching(height: 12).padding(.bottom, 4)  // phones with a Home button have no space below
        }
        // The pages go behind the edge of the cover. The tear-off leaf ends above it.
        .overlay(alignment: .top) { Color.black.opacity(screen == .today ? 0 : 0.5).frame(height: 1) }
        .sensoryFeedback(.selection, trigger: screen)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

    private func slip(_ s: Screen) -> some View {
        let isUp = s == screen
        return Button { if isUp { goToFirstPage() } else { screen = s } } label: {
            Slip(zh: s.zh, en: s.en, ink: isUp ? .inkRed : .straw)
                .frame(maxWidth: .infinity)
                .frame(height: 62, alignment: .top)
                .padding(.top, 3)
                .background {
                    Slip.Face()
                        .offset(y: isUp ? 3 : 66)
                        .animation(reduceMotion ? nil : .spring(duration: 0.36, bounce: 0.2), value: screen)
                }
                .contentShape(.rect)
        }
        .buttonStyle(SlipPress())
        .accessibilityLabel(t(s.zh, s.en))
        .accessibilityAddTraits(isUp ? .isSelected : [])
        .accessibilityShowsLargeContentViewer { Text(t(s.zh, s.en)) }
    }
}
