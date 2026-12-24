import SwiftUI

struct TodayScreen: View {
    @Binding var day: Day
    let today: Day
    @State private var showsPicker = false

    var body: some View {
        VStack(spacing: 0) {
            header.zIndex(1)

            LeafStack(day: $day)
                .padding(.horizontal, 16)
                .padding(.bottom, 22)
        }
        .background { Silk().ignoresSafeArea() }
        .sheet(isPresented: $showsPicker) { DateJump(day: $day) }
    }

    private var header: some View {
        let title = Almanac.of(day).yearTitle
        return Header(zh: title.zh, en: title.en) {
            if day != today {
                SlipButton(zh: "今天", en: "Today") { day = today }.transition(.offset(y: 60))
            }
            SlipButton(zh: "日期", en: "Date", spoken: t("选日期", "Choose a date")) { showsPicker = true }
        }
        .animation(.spring(duration: 0.34, bounce: 0.28), value: day == today)
    }
}

/// Jump by solar date. The lunar date of the choice shows below the rollers.
private struct DateJump: View {
    @Binding var day: Day
    @State private var choice: Day
    @Environment(\.dismiss) private var dismiss

    init(day: Binding<Day>) {
        _day = day
        _choice = State(initialValue: day.wrappedValue)
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 8) { DateRollers(day: $choice, range: Day.first...Day.last) }
            VStack(spacing: 2) {
                Text(choice.text(.dateTime.weekday(.wide))).song(17)
                Text(t("\(Almanac.of(choice).ganZhi.year)年 \(Almanac.of(choice).lunarDate)", Almanac.of(choice).lunarDate)).song(22, .black, relativeTo: .title2)
            }
            Button(t("翻到这天", "Open this day")) { day = choice; dismiss() }.buttonStyle(LabelButton())
        }
        .padding(30)
        .frame(maxHeight: .infinity)
        .foregroundStyle(Color.straw)
        .presentationBackground { RedPaperFace().ignoresSafeArea() }
        .presentationCornerRadius(2)
        .presentationDetents([.height(340)])
        .presentationDragIndicator(.hidden)
    }
}
