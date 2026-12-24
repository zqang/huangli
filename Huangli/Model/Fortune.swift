import Foundation
@preconcurrency import LunarSwift

enum Element: Int, CaseIterable {
    case wood, fire, earth, metal, water

    var zh: String { ["木", "火", "土", "金", "水"][rawValue] }
    var en: String { ["Wood", "Fire", "Earth", "Metal", "Water"][rawValue] }
    /// 相生: wood feeds fire, fire makes earth, and so on.
    var feeds: Element { Element(rawValue: (rawValue + 1) % 5)! }
    var fedBy: Element { Element(rawValue: (rawValue + 4) % 5)! }
    /// 相克: wood breaks earth, earth dams water, and so on.
    var controls: Element { Element(rawValue: (rawValue + 2) % 5)! }

    init(stem: String) { self = Element(rawValue: ("甲乙丙丁戊己庚辛壬癸".firstOffset(of: stem) ?? 0) / 2)! }
    init(branch: String) {
        let table: [Element] = [.water, .earth, .wood, .wood, .earth, .fire, .fire, .earth, .metal, .metal, .earth, .water]
        self = table[Zodiac.branches.firstIndex(of: branch) ?? 0]
    }

    /// 河图 numbers.
    var numbers: [Int] { [[3, 8], [2, 7], [5, 10], [4, 9], [1, 6]][rawValue] }
    var color: (zh: String, en: String) {
        [("青绿", "Green"), ("朱红", "Red"), ("土黄", "Ochre"), ("素白", "White"), ("墨黑", "Black")][rawValue]
    }
}

extension String {
    func firstOffset(of s: String) -> Int? {
        firstIndex(of: Character(s)).map { distance(from: startIndex, to: $0) }
    }
}

/// How today's branch meets yours.
enum Relation {
    case sixHarmony, threeHarmony, same, clash, harm, punish, none

    init(_ a: Int, _ b: Int) {
        let pairSum = (a + b) % 12
        let gap = (a - b + 12) % 12
        let punishments: [Set<Int>] = [[0, 3], [2, 5], [5, 8], [2, 8], [1, 10], [10, 7], [1, 7]]
        self = if gap == 6 { .clash }
        else if pairSum == 1 { .sixHarmony }
        else if gap == 4 || gap == 8 { .threeHarmony }
        else if a == b { .same }
        else if pairSum == 7 { .harm }
        else if punishments.contains([a, b]) { .punish }
        else { .none }
    }

    var points: Int {
        switch self {
        case .sixHarmony: 10
        case .threeHarmony: 8
        case .same: 2
        case .none: 0
        case .punish: -6
        case .harm: -8
        case .clash: -14
        }
    }
    var zh: String {
        switch self {
        case .sixHarmony: "六合"
        case .threeHarmony: "三合"
        case .same: "同支"
        case .none: "平和"
        case .punish: "相刑"
        case .harm: "相害"
        case .clash: "相冲"
        }
    }
    var en: String {
        switch self {
        case .sixHarmony: "Six Harmony"
        case .threeHarmony: "Three Harmony"
        case .same: "Same sign"
        case .none: "Neutral"
        case .punish: "Friction"
        case .harm: "Harm"
        case .clash: "Clash"
        }
    }
    var advice: String {
        switch self {
        case .sixHarmony: t("有人愿意帮忙，约见和求助都顺。", "People are ready to help. Ask, meet and agree today.")
        case .threeHarmony: t("与人同行更快，适合合作。", "You move faster with others. Work as a team.")
        case .same: t("自我感觉强，先听完别人再开口。", "You feel sure of yourself. Hear others out first.")
        case .none: t("无冲无合，照自己的步调走。", "No clash and no boost. Keep your own pace.")
        case .punish: t("小摩擦多，话说七分就好。", "Small friction is likely. Leave some things unsaid.")
        case .harm: t("容易误会，重要的事写下来。", "Mix-ups are likely. Put important things in writing.")
        case .clash: t("变动多，出门留足时间，大事改天。", "Plans may move. Leave early, and save big decisions for later.")
        }
    }
}

/// A reading made only from the birth chart and the day's 干支. The same input always gives the same result.
struct Fortune {
    enum Area: Int, CaseIterable, Identifiable {
        case work, money, love, health
        var id: Self { self }
        var zh: String { ["事业", "财运", "感情", "健康"][rawValue] }
        var en: String { ["Work", "Money", "Love", "Health"][rawValue] }
    }
    enum Grade: Int {
        case care, even, good, great
        init(_ score: Int) { self = score >= 80 ? .great : score >= 68 ? .good : score >= 54 ? .even : .care }
        var seal: String { t(["慎", "平", "吉", "大吉"][rawValue], ["Care", "Fair", "Good", "Great"][rawValue]) }
    }

    let god: String
    let relation: Relation
    let overall: Int
    let scores: [Area: Int]
    let helpful: Element
    let isStrong: Bool
    let helpers: [Int]
    let bestHours: [Almanac.Hour]

    var verdict: Grade { Grade(overall) }
    func grade(_ area: Area) -> Grade { Grade(scores[area] ?? 60) }

    init(birth: Birth, day: Day) {
        let chart = birth.chart
        let almanac = Almanac.of(day)
        let stem = almanac.lunar.dayGan, branch = almanac.lunar.dayZhi
        let dayBranch = Zodiac.branches.firstIndex(of: branch) ?? 0
        let mine = birth.zodiacIndex

        god = LunarUtil.SHI_SHEN[chart.dayGan + stem] ?? "比肩"
        relation = Relation(dayBranch, mine)
        (isStrong, helpful) = Self.balance(chart, knowsHour: birth.hour != nil)

        // A day whose elements feed what the chart lacks is a better day.
        let me = Element(stem: chart.dayGan)
        let wanted: Set<Element> = isStrong ? [me.feeds, me.controls, me.fedBy.fedBy] : [me, me.fedBy]
        let support = [Element(stem: stem), Element(branch: branch)].map { wanted.contains($0) ? 5 : -3 }.reduce(0, +)

        let spouse = Zodiac.branches.firstIndex(of: chart.dayZhi) ?? 0
        let base = 62 + relation.points + support + (almanac.isYellowDay ? 3 : -2)
        let delta = Self.points[god] ?? [0, 0, 0, 0]
        var result: [Area: Int] = [:]
        for area in Area.allCases {
            var score = base + delta[area.rawValue]
            if area == .love {
                score += Relation(dayBranch, spouse).points / 2
                // 财星 stands for a man's partner, 官星 for a woman's.
                if (birth.isMale ? ["正财", "偏财"] : ["正官", "七杀"]).contains(god) { score += 7 }
            }
            result[area] = min(98, max(30, score))
        }
        scores = result
        overall = result.values.reduce(0, +) / result.count

        helpers = (0..<12).filter { [.sixHarmony, .threeHarmony].contains(Relation(dayBranch, $0)) }
        bestHours = almanac.hours.filter { $0.isLucky && Relation($0.index, mine).points >= 0 }
    }

    /// ponytail: counts supporting characters, with the month branch as three. A full 用神 reading also weighs
    /// hidden stems, season and combinations; replace this function when the app needs that.
    static func balance(_ c: EightChar, knowsHour: Bool) -> (strong: Bool, helpful: Element) {
        let me = Element(stem: c.dayGan)
        let count = elementCounts(c, knowsHour: knowsHour)
        let support = (count[me] ?? 0) + (count[me.fedBy] ?? 0)
        let strong = support * 2 > count.values.reduce(0, +)
        let options = strong ? [me.feeds, me.controls, me.fedBy.fedBy] : [me.fedBy, me]
        return (strong, options.min { (count[$0] ?? 0) < (count[$1] ?? 0) } ?? me)
    }

    private static func elementCounts(_ c: EightChar, knowsHour: Bool) -> [Element: Int] {
        var count: [Element: Int] = [:]
        for stem in [c.yearGan, c.monthGan, c.dayGan] + (knowsHour ? [c.timeGan] : []) { count[Element(stem: stem), default: 0] += 1 }
        for branch in [c.yearZhi, c.dayZhi] + (knowsHour ? [c.timeZhi] : []) { count[Element(branch: branch), default: 0] += 1 }
        count[Element(branch: c.monthZhi), default: 0] += 3  // the birth month weighs most
        return count
    }

    /// Points for work, money, love and health on each 十神 day.
    private static let points: [String: [Int]] = [
        "比肩": [1, -4, 0, 5], "劫财": [-4, -11, -6, 0], "食神": [6, 6, 6, 9], "伤官": [-7, 5, -6, -2],
        "偏财": [4, 13, 3, 0], "正财": [6, 11, 4, 1], "七杀": [3, -5, -3, -9], "正官": [13, 4, 3, 0],
        "偏印": [2, -5, -5, -4], "正印": [11, 0, 2, 7],
    ]

    var godEnglish: String { Self.text[god]?.en ?? "" }
    var headline: String { Self.text[god]?.headline ?? "" }
    func advice(_ area: Area) -> String { Self.text[god]?.advice[area.rawValue] ?? "" }

    private struct Reading { let en: String, headline: String, advice: [String] }

    /// Not a constant, because the language can change.
    private static var text: [String: Reading] { [
        "比肩": Reading(en: "Peer", headline: t("今天靠自己，也靠同辈。", "A day for you and your equals."), advice: [
            t("和同事分工，各做各的强项。", "Split the work. Each person takes what they do best."),
            t("各付各的，不替人垫钱。", "Pay your own share. Do not cover for others."),
            t("像朋友一样相处最舒服。", "Be friends first. That is what works today."),
            t("体力好，适合运动。", "Your energy is good. Move your body.")]),
        "劫财": Reading(en: "Rival", headline: t("看紧钱包，话留三分。", "Hold on to your wallet and your temper."), advice: [
            t("功劳先说清楚，免得争。", "Agree on who gets credit before you start."),
            t("不借钱，不冲动下单。", "Do not lend. Do not buy on impulse."),
            t("别拿对方和别人比。", "Do not compare your partner with anyone."),
            t("应酬少喝一杯。", "At dinner, stop one drink early.")]),
        "食神": Reading(en: "Ease", headline: t("好好吃饭，好好做事。", "Eat well and work well."), advice: [
            t("想法多，写下来，做成一件。", "You have many ideas. Write them down and finish one."),
            t("手艺能换钱，可以报价。", "Your skill has a price. Quote it."),
            t("一起吃顿饭，比说道理有用。", "A shared meal does more than a long talk."),
            t("胃口好，七分饱。", "Your appetite is strong. Stop before you are full.")]),
        "伤官": Reading(en: "Edge", headline: t("才气在线，嘴下留情。", "Your talent is sharp. So is your tongue."), advice: [
            t("别当众顶撞，私下说。", "Do not correct people in public. Speak in private."),
            t("靠创意赚钱，合同要看细。", "Creative work can pay. Read the contract closely."),
            t("赢了道理，会输了心情。", "You may win the point and lose the evening."),
            t("脑子停不下来，早点关手机。", "Your mind runs late. Put the phone away early.")]),
        "偏财": Reading(en: "Windfall", headline: t("机会在外面，出去走走。", "The chance is outside. Go and meet it."), advice: [
            t("适合见客户、谈生意。", "Good for clients and deals."),
            t("有意外进账，见好就收。", "Extra money may come. Take it and stop there."),
            t("大方一点，别分心。", "Be generous, and keep your eyes on one person."),
            t("跑动多，记得喝水。", "You will be on your feet. Drink water.")]),
        "正财": Reading(en: "Income", headline: t("踏实做，钱会来。", "Steady work brings steady money."), advice: [
            t("把手上的事做完再开新的。", "Finish what is open before you start more."),
            t("适合对账、收款、谈薪水。", "Good for accounts, invoices and pay talks."),
            t("用行动表示，比说好听。", "Show it with a deed, not a speech."),
            t("按时吃饭，按时睡。", "Eat on time. Sleep on time.")]),
        "七杀": Reading(en: "Pressure", headline: t("压力是真的，一次扛一件。", "The pressure is real. Carry one thing at a time."), advice: [
            t("先做最难的，做完就轻松。", "Do the hardest task first. The rest gets lighter."),
            t("别在着急时做决定。", "Make no money decision in a hurry."),
            t("把累说出来，别闷着。", "Say that you are tired. Do not hide it."),
            t("肩颈紧，开车慢一点。", "Loosen your neck and shoulders. Drive slowly.")]),
        "正官": Reading(en: "Order", headline: t("按规矩来，今天最顺。", "Today favours people who follow the rules."), advice: [
            t("适合见上司、交文件、面试。", "Good for your manager, paperwork and interviews."),
            t("该缴的先缴，心里踏实。", "Pay what is due. You will feel lighter."),
            t("说到做到，对方会记得。", "Keep your word. It will be remembered."),
            t("坐久了，站起来走走。", "You sit too long. Stand up and walk.")]),
        "偏印": Reading(en: "Insight", headline: t("适合独处，想清楚一件事。", "Spend time alone and think one thing through."), advice: [
            t("研究、学习、写东西都好。", "Good for research, study and writing."),
            t("看不懂的投资先放着。", "Leave any investment that you do not understand."),
            t("别猜，直接问。", "Do not guess. Ask."),
            t("思虑多，睡前散步。", "Your mind is busy. Walk before bed.")]),
        "正印": Reading(en: "Support", headline: t("有人撑着你，放心往前。", "Someone has your back. Go ahead."), advice: [
            t("请教前辈，一句话省三天。", "Ask someone senior. One answer saves three days."),
            t("钱花在学习上，不亏。", "Money spent on learning comes back."),
            t("给家里打个电话。", "Call your family."),
            t("适合休息和调养。", "Rest and recover.")]),
    ] }
}
