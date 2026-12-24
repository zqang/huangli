import Foundation
import LunarSwift

enum Region: String, CaseIterable, Identifiable, Codable {
    case malaysia, singapore, china
    var id: Self { self }

    var name: String {
        switch self {
        case .malaysia: t("马来西亚", "Malaysia")
        case .singapore: t("新加坡", "Singapore")
        case .china: t("中国大陆", "China mainland")
        }
    }
    /// One character, small enough for a month cell.
    var mark: String {
        switch self {
        case .malaysia: t("马", "M")
        case .singapore: t("新", "S")
        case .china: t("中", "C")
        }
    }
}

struct Holiday: Identifiable, Equatable {
    enum Kind { case off, replacement, work }
    let region: Region
    let day: Day
    let zh: String
    let en: String
    var kind = Kind.off
    /// Set by moon sighting, or marked "subject to change" by the government.
    var tentative = false

    var id: String { "\(region)-\(day.jdn)-\(zh)" }
    var name: String { t(zh, en) }

    /// Years with a published official list. Update both tables when a new list comes out.
    static let years = 2027...2027

    static func on(_ day: Day, in regions: Set<Region>) -> [Holiday] {
        Region.allCases.filter(regions.contains).flatMap { region in
            region == .china ? china(day) : (table[day] ?? []).filter { $0.region == region }
        }
    }

    private static func china(_ day: Day) -> [Holiday] {
        let (y, m, d) = day.ymd
        guard let h = HolidayUtil.getHolidayByYmd(year: y, month: m, day: d) else { return [] }
        let zh = h.name.replacing("元旦节", with: "元旦")
        let en = ["元旦": "New Year's Day", "春节": "Spring Festival", "清明节": "Qingming", "劳动节": "Labour Day",
                  "端午节": "Dragon Boat Festival", "中秋节": "Mid-Autumn Festival", "国庆节": "National Day",
                  "国庆中秋": "National Day and Mid-Autumn"][zh] ?? zh
        return [Holiday(region: .china, day: day, zh: zh, en: en, kind: h.work ? .work : .off)]
    }

    private static let table = Dictionary(grouping: malaysia + singapore, by: \.day)

    /// Federal holidays only. Source: Prime Minister's Department list, 27 August 2026 (FMM circular GI/15/2026).
    /// A replacement day follows note 1 of that circular, for states that rest on Sunday.
    static let malaysia: [Holiday] = [
        my(2026, 12, 25, "圣诞节", "Christmas Day"),
        my(2027, 2, 6, "春节", "Chinese New Year"),
        my(2027, 2, 7, "春节初二", "Chinese New Year, day 2"),
        my(2027, 2, 8, "春节补假", "Chinese New Year, replacement", .replacement),
        my(2027, 3, 10, "开斋节", "Hari Raya Puasa", tentative: true),
        my(2027, 3, 11, "开斋节次日", "Hari Raya Puasa, day 2", tentative: true),
        my(2027, 5, 1, "劳动节", "Workers' Day"),
        my(2027, 5, 17, "哈芝节", "Hari Raya Qurban", tentative: true),
        my(2027, 5, 20, "卫塞节", "Wesak Day"),
        my(2027, 6, 6, "回历新年", "Awal Muharam"),
        my(2027, 6, 7, "国家元首诞辰", "Agong's Birthday"),
        my(2027, 6, 8, "回历新年补假", "Awal Muharam, replacement", .replacement),
        my(2027, 8, 15, "先知诞辰", "Prophet Muhammad's Birthday"),
        my(2027, 8, 16, "先知诞辰补假", "Prophet's Birthday, replacement", .replacement),
        my(2027, 8, 31, "国庆日", "National Day"),
        my(2027, 9, 16, "马来西亚日", "Malaysia Day"),
        my(2027, 10, 28, "屠妖节", "Deepavali", tentative: true),
        my(2027, 12, 25, "圣诞节", "Christmas Day"),
    ]

    /// Source: Ministry of Manpower press release, 18 June 2026.
    static let singapore: [Holiday] = [
        sg(2026, 12, 25, "圣诞节", "Christmas Day"),
        sg(2027, 1, 1, "元旦", "New Year's Day"),
        sg(2027, 2, 6, "春节", "Chinese New Year"),
        sg(2027, 2, 7, "春节初二", "Chinese New Year, day 2"),
        sg(2027, 2, 8, "春节补假", "Chinese New Year, observed", .replacement),
        sg(2027, 3, 10, "开斋节", "Hari Raya Puasa"),
        sg(2027, 3, 26, "耶稣受难日", "Good Friday"),
        sg(2027, 5, 1, "劳动节", "Labour Day"),
        sg(2027, 5, 17, "哈芝节", "Hari Raya Haji"),
        sg(2027, 5, 20, "卫塞节", "Vesak Day"),
        sg(2027, 8, 9, "国庆日", "National Day"),
        sg(2027, 10, 28, "屠妖节", "Deepavali"),
        sg(2027, 12, 25, "圣诞节", "Christmas Day"),
    ]

    private static func my(_ y: Int, _ m: Int, _ d: Int, _ zh: String, _ en: String, _ kind: Kind = .off, tentative: Bool = false) -> Holiday {
        Holiday(region: .malaysia, day: Day(y, m, d), zh: zh, en: en, kind: kind, tentative: tentative)
    }
    private static func sg(_ y: Int, _ m: Int, _ d: Int, _ zh: String, _ en: String, _ kind: Kind = .off) -> Holiday {
        Holiday(region: .singapore, day: Day(y, m, d), zh: zh, en: en, kind: kind)
    }
}
