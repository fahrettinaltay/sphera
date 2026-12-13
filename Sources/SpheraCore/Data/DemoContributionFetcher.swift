import Foundation

/// Generates realistic 53-week contribution data for live desktop preview (`--demo`).
public final class DemoContributionFetcher: ContributionFetching {
    public init() {}

    public func fetch(username: String, token: String) async throws -> [ContributionWeek] {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")

        let startApprox = calendar.date(byAdding: .day, value: -364, to: today)!
        let weekdayOfStart = calendar.component(.weekday, from: startApprox) - 1
        let gridStart = calendar.date(byAdding: .day, value: -weekdayOfStart, to: startApprox)!

        var weeks: [ContributionWeek] = []
        var current = gridStart
        var seed: UInt64 = 42_1337

        func nextRand() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) & 0xFFFF) / Double(0xFFFF)
        }

        while current <= today {
            var days: [ContributionDay] = []
            let firstDay = formatter.string(from: current)
            for _ in 0..<7 {
                guard current <= today else { break }
                let wd = calendar.component(.weekday, from: current) - 1
                let dateStr = formatter.string(from: current)
                let daysFromToday = calendar.dateComponents([.day], from: current, to: today).day ?? 0

                let level: Int
                let count: Int
                if daysFromToday <= 11 {
                    let r = nextRand()
                    level = r > 0.65 ? 4 : (r > 0.35 ? 3 : 2)
                    count = level * 3 + Int(r * 4)
                } else {
                    let weekendFactor = (wd == 0 || wd == 6) ? 0.55 : 1.0
                    let r = nextRand() * weekendFactor
                    switch r {
                    case ..<0.32: level = 0; count = 0
                    case ..<0.55: level = 1; count = 1 + Int(r * 4)
                    case ..<0.76: level = 2; count = 4 + Int(r * 5)
                    case ..<0.90: level = 3; count = 8 + Int(r * 6)
                    default:      level = 4; count = 14 + Int(r * 10)
                    }
                }

                days.append(ContributionDay(id: dateStr, date: dateStr, weekday: wd, count: count, level: level))
                current = calendar.date(byAdding: .day, value: 1, to: current)!
            }
            if !days.isEmpty {
                weeks.append(ContributionWeek(id: firstDay, firstDay: firstDay, days: days))
            }
        }
        return weeks
    }
}

/// In-memory credentials store for `--demo` mode and unit tests (Liskov Substitution Principle).
public final class InMemoryCredentialsStore: CredentialsStoring {
    private var credentials: GitHubCredentials?

    public init(credentials: GitHubCredentials? = nil) {
        self.credentials = credentials
    }

    public func loadCredentials() -> GitHubCredentials? { credentials }

    public func saveCredentials(_ credentials: GitHubCredentials) throws {
        self.credentials = credentials
    }
}

/// No-op snapshot cache used in `--demo` mode so preview data never overwrites real user cache.
public final class NoOpSnapshotCache: SnapshotCaching {
    public init() {}

    public func loadSnapshot() -> ContributionSnapshot? { nil }
    public func saveSnapshot(_ snapshot: ContributionSnapshot) {}
}
