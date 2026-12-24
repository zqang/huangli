import LunarSwift
import SwiftUI

/// 四柱八字
struct ChartScreen: View {
    let birth: Birth

    private struct Pillar: Identifiable {
        let name: String, god: String, stem: String, branch: String, hidden: [String], naYin: String
        var id: String { name }
    }

    var body: some View {
        let c = birth.chart
        let knowsHour = birth.hour != nil
        let pillars = [
            Pillar(name: t("年柱", "Year"), god: c.yearShiShenGan, stem: c.yearGan, branch: c.yearZhi, hidden: c.yearHideGan, naYin: c.yearNaYin),
            Pillar(name: t("月柱", "Month"), god: c.monthShiShenGan, stem: c.monthGan, branch: c.monthZhi, hidden: c.monthHideGan, naYin: c.monthNaYin),
            Pillar(name: t("日柱", "Day"), god: "日主", stem: c.dayGan, branch: c.dayZhi, hidden: c.dayHideGan, naYin: c.dayNaYin),
        ] + (knowsHour ? [Pillar(name: t("时柱", "Hour"), god: c.timeShiShenGan, stem: c.timeGan, branch: c.timeZhi, hidden: c.timeHideGan, naYin: c.timeNaYin)] : [])
        let me = Element(stem: c.dayGan)
        let balance = Fortune.balance(c, knowsHour: knowsHour)

        Board(zh: "我的八字", en: "Birth chart", back: .fortune) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(pillars) { p in
                    VStack(spacing: 6) {
                        Text(p.name).song(16, .regular, relativeTo: .subheadline)
                        small(p.god)
                        Text(sayStem(p.stem).replacing(" ", with: "\n")).song(isChinese ? 44 : 20, isChinese ? .brush : .black, relativeTo: .largeTitle).foregroundStyle(ink(Element(stem: p.stem)))
                        Text(sayBranch(p.branch)).song(isChinese ? 44 : 20, isChinese ? .brush : .black, relativeTo: .largeTitle).foregroundStyle(ink(Element(branch: p.branch)))
                        small(p.naYin)
                        Text(isChinese ? p.hidden.joined(separator: " ") : p.hidden.map { Element(stem: $0).en }.joined(separator: "\n")).song(15, .regular)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .sheet()

            VStack(alignment: .leading, spacing: 12) {
                Text(t("五行", "Five elements")).song(22, .brush, relativeTo: .title3)
                ForEach(Element.allCases, id: \.self) { e in
                    ColumnRow(width: isChinese ? 28 : 64) {
                        Text(t(e.zh, e.en)).song(17)
                    } content: {
                        // The characters of the chart that belong to this element.
                        let mine = pillars.map(\.stem).filter { Element(stem: $0) == e }.map(sayStem) + pillars.map(\.branch).filter { Element(branch: $0) == e }.map(sayBranch)
                        HStack(alignment: .firstTextBaseline) {
                            Text(mine.joined(separator: t(" ", ", "))).song(isChinese ? 24 : 17, .black, relativeTo: .title2).foregroundStyle(ink(e))
                            Spacer(minLength: 0)
                            Text(verbatim: "\(mine.count)").song(17)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(t("日主\(c.dayGan)\(me.zh)，\(balance.strong ? "偏旺" : "偏弱")，喜\(balance.helpful.zh)。这是只看字数和月令的简易判断。",
                       "Your day master is \(sayStem(c.dayGan)), on the \(balance.strong ? "strong" : "weak") side. \(balance.helpful.en) helps you. This is a simple reading from the count of the elements and the birth month."))
                    .song(17, .regular, relativeTo: .callout)
            }
            .sheet()

            VStack(alignment: .leading, spacing: 12) {
                Text(t("大运", "Ten-year cycles")).song(22, .brush, relativeTo: .title3)
                let thisYear = Day.today.year
                ForEach(c.getYun(gender: birth.isMale ? 1 : 0).getDaYun(n: 9).dropFirst(), id: \.index) { cycle in
                    let isNow = cycle.startYear...cycle.endYear ~= thisYear
                    HStack {
                        Text(sayPillar(cycle.ganZhi)).song(20, isNow ? .black : .regular)
                        Spacer()
                        let years = Text(verbatim: "\(cycle.startYear)–\(cycle.endYear)")
                        let age = Text(t("\(cycle.startAge)岁起", "from age \(cycle.startAge)"))
                        ViewThatFits(in: .horizontal) {
                            HStack { years; age.frame(minWidth: 100, alignment: .trailing) }
                            VStack(alignment: .trailing) { years; age }
                        }
                    }
                    .foregroundStyle(isNow ? Color.inkRed : .inkBlack)
                    .accessibilityElement(children: .combine)
                }
                Text(t("年龄是虚岁。出生时间按钟表时间，没有换算真太阳时；马来西亚和新加坡的真太阳时大约晚一小时，时柱可能因此不同。",
                       "Ages use the Chinese count, where birth is one. The app uses clock time, not true solar time. In Malaysia and Singapore true solar time is about one hour behind, so the hour pillar can differ."))
                    .note().foregroundStyle(Color.inkSoft)
            }
            .sheet()
        }
    }

    private func small(_ term: String) -> some View {
        Text(say(term)).song(isChinese ? 15 : 14, isChinese ? .bold : .regular)
    }

    private func ink(_ e: Element) -> Color {
        [.inkGreen, .inkRed, .inkEarth, .inkSoft, .inkBlue][e.rawValue]
    }
}
