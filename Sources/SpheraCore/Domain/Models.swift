import Foundation

/// Represents a single day's GitHub contribution data.
public struct ContributionDay: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let date: String
    public let weekday: Int // 0 = Sunday ... 6 = Saturday
    public let count: Int
    public let level: Int

    public init(id: String, date: String, weekday: Int, count: Int, level: Int) {
        self.id = id
        self.date = date
        self.weekday = weekday
        self.count = count
        self.level = level
    }
}

/// Represents one calendar week column from GitHub's contribution calendar.
public struct ContributionWeek: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let firstDay: String
    public let days: [ContributionDay]

    public init(id: String, firstDay: String, days: [ContributionDay]) {
        self.id = id
        self.firstDay = firstDay
        self.days = days
    }
}

/// Cached payload stored on disk for instant startup before network sync.
public struct ContributionSnapshot: Codable, Equatable, Sendable {
    public let username: String
    public let weeks: [ContributionWeek]
    public let fetchedAt: Date

    public init(username: String, weeks: [ContributionWeek], fetchedAt: Date) {
        self.username = username
        self.weeks = weeks
        self.fetchedAt = fetchedAt
    }
}

/// Persisted GitHub credentials stored with user-only permissions (0600).
public struct GitHubCredentials: Codable, Equatable, Sendable {
    public let username: String
    public let token: String

    public init(username: String, token: String) {
        self.username = username
        self.token = token
    }
}

/// Aggregated statistics derived from contribution days.
public struct ContributionStats: Equatable, Sendable {
    public let totalInRange: Int
    public let currentStreak: Int
    public let longestStreak: Int
    public let todayCount: Int

    public init(totalInRange: Int, currentStreak: Int, longestStreak: Int, todayCount: Int) {
        self.totalInRange = totalInRange
        self.currentStreak = currentStreak
        self.longestStreak = longestStreak
        self.todayCount = todayCount
    }

    public static func compute(displayedWeeks: [ContributionWeek], allWeeks: [ContributionWeek]) -> ContributionStats {
        let displayedDays = displayedWeeks.flatMap(\.days)
        let allDays = allWeeks.flatMap(\.days)
        let total = displayedDays.reduce(0) { $0 + $1.count }
        let todayCount = allDays.last?.count ?? 0

        // Current streak: walk backwards from today (if today has 0 commits, allow yesterday to keep active streak)
        var currentStreak = 0
        if !allDays.isEmpty {
            var idx = allDays.count - 1
            if allDays[idx].count == 0 && idx > 0 {
                idx -= 1
            }
            while idx >= 0 && allDays[idx].count > 0 {
                currentStreak += 1
                idx -= 1
            }
        }

        // Longest streak across the displayed window
        var longestStreak = 0
        var running = 0
        for day in displayedDays {
            if day.count > 0 {
                running += 1
                if running > longestStreak { longestStreak = running }
            } else {
                running = 0
            }
        }

        return ContributionStats(
            totalInRange: total,
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            todayCount: todayCount
        )
    }
}
