import Foundation
import LunarSwift
import Testing
@testable import Huangli

@Suite struct HuangliTests {
    @Test func dayNumbersMatchFoundation() {
        for offset in stride(from: 0, to: 72000, by: 37) {
            let day = Day.first + offset
            #expect(Day(day.date) == day)
            #expect(Calendar(identifier: .gregorian).component(.weekday, from: day.date) == day.weekday + 1)
        }
    }

    /// Apple's own Chinese calendar is an independent check on LunarSwift.
    @Test func lunarDatesMatchApple() {
        var chinese = Calendar(identifier: .chinese)
        chinese.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        var noon = Calendar(identifier: .gregorian)
        noon.timeZone = chinese.timeZone
        for jdn in Day(2020, 1, 1).jdn...Day(2040, 12, 31).jdn {
            let day = Day(jdn: jdn), (y, m, d) = day.ymd
            let c = chinese.dateComponents([.month, .day], from: noon.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!)
            let lunar = Almanac.of(day).lunar
            #expect(abs(lunar.month) == c.month && lunar.day == c.day, "\(y)-\(m)-\(d)")
            #expect((lunar.month < 0) == (c.isLeapMonth ?? false), "\(y)-\(m)-\(d)")
        }
    }

    @Test func knownDays() {
        let language = AppLanguage.shared.isChinese
        defer { AppLanguage.shared.isChinese = language }
        AppLanguage.shared.isChinese = true
        let eve = Almanac.of(Day(2026, 12, 24))
        #expect(eve.lunarDate == "十一月十六")
        #expect(eve.ganZhi == ("丙午", "庚子", "壬申"))
        #expect(eve.hours.count == 12)
        #expect(Almanac.of(Day(2027, 2, 5)).festivals == ["除夕"])
        #expect(Almanac.of(Day(2027, 2, 6)).festivals == ["春节"])
        #expect(Almanac.of(Day(2027, 4, 5)).festivals == ["清明节"])
        #expect(Almanac.of(Day(2027, 8, 16)).festivals == ["中元节"])
    }

    /// The weekdays printed in the two government lists catch a mistyped date.
    @Test func holidayTablesMatchTheOfficialWeekdays() {
        let malaysia = [5, 6, 0, 1, 3, 4, 6, 1, 4, 0, 1, 2, 0, 1, 2, 4, 4, 6]
        let singapore = [5, 5, 6, 0, 1, 3, 5, 6, 1, 4, 1, 4, 6]
        #expect(Holiday.malaysia.map(\.day.weekday) == malaysia)
        #expect(Holiday.singapore.map(\.day.weekday) == singapore)
        // The State Council notice: 5–13 February off, 31 January and 14 February at work.
        #expect(Holiday.on(Day(2027, 2, 5), in: [.china]).first?.kind == .off)
        #expect(Holiday.on(Day(2027, 1, 31), in: [.china]).first?.kind == .work)
        #expect(Holiday.on(Day(2027, 2, 14), in: [.china]).first?.kind == .work)
    }

    /// The rollers must never give a date that does not exist or that is outside the range.
    @Test func rollersStayOnRealDates() {
        let range = Day(1901, 1, 1)...Day(2026, 12, 24)
        #expect(Day.nearest(2025, 2, 31, in: range) == Day(2025, 2, 28))
        #expect(Day.nearest(2024, 2, 30, in: range) == Day(2024, 2, 29))
        #expect(Day.nearest(2025, 12, 31, in: range) == Day(2025, 12, 31))
        #expect(Day.nearest(2026, 12, 31, in: range) == Day(2026, 12, 24))
    }

    @Test func everyYearHasItsTermsInOrder() {
        let names = Almanac.terms(in: 2027).map(\.name)
        #expect(names.first == "小寒" && names.last == "冬至")
        for year in 2020...2040 {
            let terms = Almanac.terms(in: year)
            #expect(terms.map(\.name) == names && names.count == 24, "\(year)")
            // The year wheel prints one month name for each pair.
            #expect(terms.enumerated().allSatisfy { $1.day.month == $0 / 2 + 1 }, "\(year)")
        }
        #expect([Day(2027, 1, 10), Day(2027, 2, 5), Day(2027, 5, 7), Day(2027, 8, 9), Day(2027, 11, 8)].map { Almanac.of($0).season } == [3, 0, 1, 2, 3])
        #expect(Almanac.festivals(in: 2027).map(\.name).contains("中秋节"))
    }

    @Test func pillarsAreReadable() {
        #expect(Birth(year: 1995, month: 6, day: 15, isMale: true).pillars == "乙亥 壬午 丁丑")
        #expect(Birth(year: 1995, month: 6, day: 15, hour: 9, isMale: true).pillars == "乙亥 壬午 丁丑 乙巳")
    }

    @Test func branchRelations() {
        #expect(Relation(0, 6) == .clash)
        #expect(Relation(0, 1) == .sixHarmony)
        #expect(Relation(8, 0) == .threeHarmony && Relation(8, 4) == .threeHarmony)
        #expect(Relation(0, 7) == .harm)
        #expect(Relation(11, 2) == .sixHarmony)
        #expect(Relation(3, 10) == .sixHarmony)
    }

    @Test func fortuneIsStableAndUsesTheWholeRange() {
        let birth = Birth(year: 1996, month: 5, day: 20, hour: 9, isMale: true)
        var grades: Set<Int> = []
        for offset in 0..<120 {
            let day = Day(2027, 1, 1) + offset
            let a = Fortune(birth: birth, day: day), b = Fortune(birth: birth, day: day)
            #expect(a.overall == b.overall && a.scores == b.scores)
            #expect(!a.headline.isEmpty && Fortune.Area.allCases.allSatisfy { !a.advice($0).isEmpty })
            grades.insert(a.verdict.rawValue)
        }
        #expect(grades.count == 4)
    }

    /// Every term that a year of almanac pages can show has an English explanation.
    @Test func everyTermIsExplained() {
        var missing: Set<String> = []
        for offset in 0..<800 {
            let a = Almanac.of(Day(2026, 1, 1) + offset)
            let hourTerms = offset < 60 ? a.hours.flatMap { $0.time.yi + $0.time.ji } : []
            let l = a.lunar
            let terms = a.yi + a.ji + hourTerms + a.festivals + a.folkDays + [a.term].compactMap { $0 }
                + [l.zhiXing, l.dayTianShen, l.dayNaYin, l.pengZuGan, l.pengZuZhi, l.dayChongShengXiao, l.daySha,
                   l.dayPositionXiDesc, l.dayPositionCaiDesc, l.dayPositionFuDesc, l.wuHou]
            missing.formUnion(terms.filter { $0 != "无" && Glossary.english[$0] == nil })
        }
        #expect(missing.isEmpty, "\(missing)")
    }
    /// The English app shows no Chinese character.
    @Test func englishIsOnlyEnglish() {
        let language = AppLanguage.shared.isChinese
        defer { AppLanguage.shared.isChinese = language }
        AppLanguage.shared.isChinese = false
        var mixed: Set<String> = []
        let births = [Birth(year: 1995, month: 6, day: 15, isMale: true), Birth(year: 1988, month: 2, day: 4, hour: 23, isMale: false)]
        for offset in 0..<800 {
            let a = Almanac.of(Day(2026, 1, 1) + offset), g = a.ganZhi
            var texts = [a.lunarDate, a.gridLabel, a.nextTerm, a.luckyTimes, a.mansion, a.foetusPlace, a.moon, a.coldCount ?? "", a.hotCount ?? "", a.yearTitle.en, a.day.spoken]
            texts += [g.year, g.month, g.day].map(sayPillar) + Holiday.on(a.day, in: Set(Region.allCases)).flatMap { [$0.name, $0.region.name, $0.region.mark] }
            for birth in births {
                let f = Fortune(birth: birth, day: a.day)
                texts += [f.headline, f.verdict.seal, f.godEnglish, f.relation.advice, birth.spokenPillars] + Fortune.Area.allCases.map(f.advice)
            }
            mixed.formUnion(texts.filter { $0.contains { ("\u{2E80}"..."\u{9FFF}").contains($0) } })
        }
        #expect(mixed.isEmpty, "\(mixed)")
        #expect(Almanac.of(Day(2026, 12, 24)).lunarDate == "Lunar month 11, day 16")
        #expect(sayPillar("丙午") == "Fire Horse" && sayStem("乙") == "Yin Wood")
        #expect(Almanac.of(Day(2026, 12, 24)).luckyTimes == "23–3, 7–11, 13–15, 19–21")
    }
    /// A missing file would only be silent, so nobody would see it.
    @Test func everySoundLoads() {
        for sound in Sound.allCases { #expect(sound.isLoaded, "\(sound.rawValue).wav") }
    }
    /// The vertical columns keep every term, in order, and no column is deeper than the page.
    @Test func columnsKeepEveryTerm() {
        let terms = ["嫁娶", "祭祀", "余事勿取", "开光", "会亲友", "入宅"]
        let columns = TermColumns.set(terms, depth: 7.2)
        #expect(columns.flatMap(\.self) == terms)
        #expect(columns == [["嫁娶", "祭祀"], ["余事勿取", "开光"], ["会亲友", "入宅"]])
        #expect(TermColumns.set(["嫁娶", "祭祀", "祈福"], depth: 7.2).count == 1)
        #expect(TermColumns.set(["嫁娶", "祭祀", "祈福"], depth: 7.2, head: 2.1) == [["嫁娶", "祭祀"], ["祈福"]])  // the mark takes room from the first column only
    }
}
