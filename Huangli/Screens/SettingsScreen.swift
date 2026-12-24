import SwiftUI

struct SettingsScreen: View {
    /// The screen below. The slip that goes back has its name.
    let from: Screen
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var store = store
        @Bindable var language = AppLanguage.shared
        Board(zh: "设置", en: "Settings", back: from) {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("语言", "Language")).song(22, .brush, relativeTo: .title3)
                // Each language has its own name, so that everybody finds theirs.
                Choice(options: [.init(value: true, zh: "中文", en: "中文"), .init(value: false, zh: "English", en: "English")], selection: $language.isChinese, cell: 120)
            }
            .sheet()

            VStack(alignment: .leading, spacing: 10) {
                Text(t("公共假期", "Public holidays")).song(22, .brush, relativeTo: .title3)
                ForEach(Region.allCases) { region in
                    Toggle(region.name, isOn: $store.regions[contains: region]).toggleStyle(StampToggle(mark: region.mark))
                }
                Text(t("盖了章的地方，假期会用同一个红字标在月历上。", "The month view marks the holidays of each stamped place with the same red letter."))
                    .note().foregroundStyle(Color.inkSoft)
                Text(t("马来西亚只列联邦假期，不含各州假期；补假适用于星期日休息的州属。", "Malaysia shows federal holidays, not state holidays. Replacement days are for states that rest on Sunday."))
                    .note().foregroundStyle(Color.inkSoft)
            }
            .sheet()

            VStack(alignment: .leading, spacing: 10) {
                Text(t("关于", "About")).song(22, .brush, relativeTo: .title3)
                Text(t("运势按你的八字和当天干支推算，同一天的结果不会变。黄历和运势是传统文化，仅供参考，不能代替医疗、法律或理财意见。",
                       "The fortune comes from your birth chart and the day's stem and branch, so one day always gives one result. The almanac and the fortune are tradition. They do not replace medical, legal or financial advice."))
                Text(t("历法数据来自开源项目 LunarSwift。", "Calendar data comes from the open-source project LunarSwift."))
                // The App Store asks for this link in the app.
                Link(destination: URL(string: "https://github.com/zqang/huangli/blob/main/PRIVACY.md")!) {
                    Text(t("隐私政策", "Privacy policy")).underline().frame(minHeight: 44).contentShape(.rect)
                }
                .foregroundStyle(Color.inkRed)
                Text(Self.license).note().foregroundStyle(Color.inkSoft)
            }
            .sheet()
        }
    }

    /// The MIT licence asks that this notice ships with the app.
    private static let license = """
    MIT License. Copyright (c) 2023 6tail

    Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
    """
}

extension Set {
    /// Lets a toggle bind to membership.
    subscript(contains element: Element) -> Bool {
        get { contains(element) }
        set { if newValue { insert(element) } else { remove(element) } }
    }
}
