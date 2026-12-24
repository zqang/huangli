// Prints what the iPhone app says about many days. The Android tests must give the same text, so the two apps agree.
// Run: cd Tools/golden && for l in en zh-Hans; do swift run -q golden -AppleLanguages "($l)" | gzip -9n > ../../android/app/src/test/resources/golden-${l%%-*}.txt.gz; done
import Foundation
import LunarSwift

func row(_ parts: Any...) { print(parts.map { ($0 as? [String])?.joined(separator: " ") ?? "\($0)" }.joined(separator: "|")) }

let everyDay = Array(Day(2026, 12, 1).jdn...Day(2028, 1, 31).jdn), sample = Array(stride(from: Day.first.jdn, through: Day.last.jdn, by: 37))
for jdn in sample + everyDay {
    let day = Day(jdn: jdn), a = Almanac.of(day), l = a.lunar
    row("day", "\(day.year)-\(day.month)-\(day.day)", day.weekday, a.lunarDate, l.dayInChinese, a.ganZhi.year, a.ganZhi.month, a.ganZhi.day, a.zodiac, a.gridLabel, a.gridLabelIsSpecial,
        a.season, a.term ?? "", a.nextTerm, a.festivals, a.folkDays, a.yi, a.ji, a.isYellowDay, a.hours.map { "\($0.time.ganZhi)\($0.isLucky)\($0.range)" }, a.luckyTimes, a.yearTitle.en)
    row("say", sayPillar(a.ganZhi.year), sayPillar(a.ganZhi.day), sayStem(l.dayGan), sayBranch(l.dayZhi), a.mansion, a.moon, a.coldCount ?? "", a.hotCount ?? "", a.yi.map(say))
    row("foetus", a.foetusPlace)
    row("back", l.dayChongShengXiao, l.daySha, l.zhiXing, l.dayTianShen, l.dayTianShenType, l.gong, l.xiu, l.zheng, l.animal, l.xiuLuck, l.dayNaYin, l.dayPositionXiDesc, l.dayPositionCaiDesc,
        l.dayPositionFuDesc, l.dayPositionTai, l.pengZuGan, l.pengZuZhi, l.dayJiShen, l.dayXiongSha, l.yueXiang, l.wuHou, l.shuJiu?.fullString ?? "", l.fu?.fullString ?? "")
    if jdn % 10 == 0 { for h in a.hours { row("hour", h.time.yi, h.time.ji) } }
    for h in Holiday.on(day, in: Set(Region.allCases)) { row("holiday", h.region.rawValue, h.name, h.region.name, h.region.mark, h.kind, h.tentative) }
}
for year in [1901, 1950, 2026, 2027, 2028, 2099] {
    for t in Almanac.terms(in: year) { row("term", t.day.jdn, t.name, t.clock) }
    for f in Almanac.festivals(in: year) { row("festival", f.day.jdn, f.name) }
}
for birth in [Birth(year: 1995, month: 6, day: 15, isMale: true), Birth(year: 1988, month: 2, day: 4, hour: 23, minute: 30, isMale: false),
              Birth(year: 1960, month: 12, day: 31, hour: 0, isMale: true), Birth(year: 2001, month: 5, day: 23, hour: 9, minute: 5, isMale: false)] {
    let c = birth.chart, balance = Fortune.balance(c, knowsHour: birth.hour != nil)
    row("birth", birth.pillars, birth.spokenPillars, birth.zodiacIndex, balance.strong, balance.helpful.en, c.yearShiShenGan, c.monthShiShenGan, c.timeShiShenGan, c.yearHideGan, c.dayHideGan, c.yearNaYin, c.timeNaYin)
    for d in c.getYun(gender: birth.isMale ? 1 : 0).getDaYun(n: 9).dropFirst() { row("cycle", d.ganZhi, d.startYear, d.endYear, d.startAge) }
    for offset in 0..<120 {
        let f = Fortune(birth: birth, day: Day(2026, 12, 24) + offset)
        row("fortune", f.god, f.godEnglish, f.relation.zh, f.relation.en, f.relation.advice, f.overall, f.verdict.seal, f.headline, f.helpful.color.zh, f.helpful.color.en,
            f.helpful.numbers.map(String.init), f.helpers.map(String.init), f.bestHours.map(\.zhi))
        for area in Fortune.Area.allCases { row("area", area.zh, area.en, f.scores[area]!, f.grade(area).seal, f.advice(area)) }
    }
}
