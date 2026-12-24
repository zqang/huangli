import Foundation
import LunarSwift
import Observation

/// What the user told the app. It stays in UserDefaults on this phone.
@Observable final class Store {
    var birth: Birth? { didSet { save(birth, "birth") } }
    var regions: Set<Region> { didSet { save(regions, "regions") } }

    init() {
        birth = Self.load("birth")
        regions = Self.load("regions") ?? Set(Region.allCases)
    }

    private func save(_ value: some Encodable, _ key: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
    }
    private static func load<T: Decodable>(_ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}

struct Birth: Codable, Hashable {
    var year: Int, month: Int, day: Int
    /// nil when the birth time is not known.
    var hour: Int?
    var minute = 0
    var isMale: Bool

    /// Clock time as entered. The app does not convert it to true solar time.
    var chart: EightChar {
        Solar.fromYmdHms(year: year, month: month, day: day, hour: hour ?? 12, minute: minute).lunar.eightChar
    }
    /// The pillars in one line. There is no hour pillar when the birth time is not known.
    var pillars: String {
        let c = chart
        return ([c.year, c.month, c.day] + (hour == nil ? [] : [c.time])).joined(separator: " ")
    }
    var spokenPillars: String { list(pillars.split(separator: " ").map { sayPillar(String($0)) }) }
    /// Zodiac by 立春, to match the year pillar.
    var zodiacIndex: Int { Zodiac.branches.firstIndex(of: chart.yearZhi) ?? 0 }
}
