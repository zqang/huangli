import SwiftUI

@main
struct HuangliApp: App {
    @State private var store = Store()

    init() { PrintFont.shared.load() }
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .overlay { if !PrintFont.shared.isSettled { Silk().ignoresSafeArea() } }
                .task { Sound.load() }
        }
    }
}

struct RootView: View {
    @State private var screen = Screen.today
    @State private var day = Day.today
    @State private var today = Day.today
    @State private var fortunePath: [Birth] = []
    @State private var toolPath: [Tool] = []
    @State private var showsSettings = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 0) {
            // TabView keeps each screen alive. The slips below replace its bar.
            TabView(selection: $screen) {
                Tab(value: .today) { TodayScreen(day: $day, today: today).toolbarVisibility(.hidden, for: .tabBar) }
                Tab(value: .month) { MonthScreen(day: day, today: today, open: open).toolbarVisibility(.hidden, for: .tabBar) }
                Tab(value: .fortune) { FortuneScreen(today: today, path: $fortunePath).toolbarVisibility(.hidden, for: .tabBar) }
                Tab(value: .more) { MoreScreen(today: today, path: $toolPath, open: open).toolbarVisibility(.hidden, for: .tabBar) }
            }
            SlipBar(screen: $screen) {
                fortunePath = []
                toolPath = []
            }
        }
        .background { Silk().ignoresSafeArea() }
        .environment(\.showsSettings, $showsSettings)
        .fullScreenCover(isPresented: $showsSettings) { SettingsScreen(from: screen) }
        .onChange(of: scenePhase, initial: true) {
            refreshToday()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refreshToday() }
    }

    private func open(_ day: Day) {
        self.day = day
        screen = .today
    }

    /// Follows midnight, but leaves the page alone when the user is looking at another date.
    private func refreshToday() {
        let now = Day.today
        guard now != today else { return }
        if day == today { day = now }
        today = now
    }
}
