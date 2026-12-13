import Foundation
import Testing
@testable import SpheraCore

@Suite("Sphera Core Tests")
struct SpheraCoreTests {

    // MARK: - ContributionStats

    @Test("Computes total, active streak, longest streak, and today count")
    func statsWithActiveToday() {
        let week = makeWeek(counts: [0, 2, 0, 1, 4, 3, 5])
        let stats = ContributionStats.compute(displayedWeeks: [week], allWeeks: [week])

        #expect(stats.totalInRange == 15)
        #expect(stats.currentStreak == 4)
        #expect(stats.longestStreak == 4)
        #expect(stats.todayCount == 5)
    }

    @Test("Preserves active streak when today has 0 commits yet")
    func statsPreserveYesterdayStreak() {
        let week = makeWeek(counts: [0, 0, 3, 2, 1, 4, 0])
        let stats = ContributionStats.compute(displayedWeeks: [week], allWeeks: [week])

        #expect(stats.todayCount == 0)
        #expect(stats.currentStreak == 4)
        #expect(stats.longestStreak == 4)
    }

    @Test("Resets current streak when both yesterday and today are zero")
    func statsResetBrokenStreak() {
        let week = makeWeek(counts: [5, 4, 3, 0, 0, 0, 0])
        let stats = ContributionStats.compute(displayedWeeks: [week], allWeeks: [week])

        #expect(stats.currentStreak == 0)
        #expect(stats.longestStreak == 3)
    }

    // MARK: - CalendarFormatter

    @Test("Skips overlapping month labels closer than minimum gap")
    func monthLabelsPreventOverlap() {
        let weeks = [
            ContributionWeek(id: "2026-01-28", firstDay: "2026-01-28", days: [
                ContributionDay(id: "2026-01-28", date: "2026-01-28", weekday: 3, count: 1, level: 1)
            ]),
            ContributionWeek(id: "2026-02-01", firstDay: "2026-02-01", days: [
                ContributionDay(id: "2026-02-01", date: "2026-02-01", weekday: 0, count: 2, level: 2)
            ]),
            ContributionWeek(id: "2026-02-08", firstDay: "2026-02-08", days: [
                ContributionDay(id: "2026-02-08", date: "2026-02-08", weekday: 0, count: 2, level: 2)
            ]),
            ContributionWeek(id: "2026-03-01", firstDay: "2026-03-01", days: [
                ContributionDay(id: "2026-03-01", date: "2026-03-01", weekday: 0, count: 2, level: 2)
            ])
        ]

        let labels = CalendarFormatter.monthLabels(for: weeks, step: 13, minimumGap: 30)
        #expect(labels.map(\.name) == ["Jan", "Mar"])
    }

    // MARK: - ScreenBoundsHelper (Single & Multi-Monitor)

    @Test("Single monitor clamps all four outer edges strictly inside visible frame")
    func singleMonitorClampsEdges() {
        let screen = ScreenGeometry(
            frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
            visibleFrame: CGRect(x: 0, y: 60, width: 1440, height: 815)
        )
        let size = CGSize(width: 790, height: 228)
        let margin: CGFloat = 18

        let clampedBL = ScreenBoundsHelper.clampDuringDrag(
            origin: CGPoint(x: -500, y: -200),
            size: size,
            mouseLocation: CGPoint(x: 10, y: 10),
            screens: [screen],
            edgeMargin: margin
        )
        #expect(clampedBL.x == -margin)
        #expect(clampedBL.y == 60 - margin)

        let clampedTR = ScreenBoundsHelper.clampDuringDrag(
            origin: CGPoint(x: 2000, y: 2000),
            size: size,
            mouseLocation: CGPoint(x: 1400, y: 850),
            screens: [screen],
            edgeMargin: margin
        )
        #expect(clampedTR.x == 1440 - size.width + margin)
        #expect(clampedTR.y == 875 - size.height + margin)
    }

    @Test("Dual monitors allow crossing shared border and settle cleanly on destination monitor")
    func dualMonitorCrossingAndSettle() {
        let leftScreen = ScreenGeometry(
            frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
            visibleFrame: CGRect(x: 0, y: 60, width: 1440, height: 815)
        )
        let rightScreen = ScreenGeometry(
            frame: CGRect(x: 1440, y: 0, width: 1920, height: 1080),
            visibleFrame: CGRect(x: 1440, y: 0, width: 1920, height: 1055)
        )
        let size = CGSize(width: 790, height: 228)
        let margin: CGFloat = 18

        let crossing = ScreenBoundsHelper.clampDuringDrag(
            origin: CGPoint(x: 1200, y: 300),
            size: size,
            mouseLocation: CGPoint(x: 1400, y: 400),
            screens: [leftScreen, rightScreen],
            edgeMargin: margin
        )
        #expect(crossing.x == 1200)

        let settled = ScreenBoundsHelper.clampToSingleScreen(
            origin: CGPoint(x: 1200, y: 300),
            size: size,
            screens: [leftScreen, rightScreen],
            edgeMargin: margin
        )
        #expect(settled.x == 1440 - margin)
    }

    // MARK: - DemoContributionFetcher & ViewModel (DIP / LSP)

    @Test("Demo fetcher generates valid 52-54 week contribution calendar")
    func demoFetcherValidCalendar() async throws {
        let fetcher = DemoContributionFetcher()
        let weeks = try await fetcher.fetch(username: "preview", token: "demo")

        #expect(weeks.count >= 52 && weeks.count <= 54)
        for day in weeks.flatMap(\.days) {
            #expect((0...6).contains(day.weekday))
            #expect((0...4).contains(day.level))
            #expect(day.count >= 0)
        }
    }

    @Test("ViewModel refreshes data and persists snapshot via injected protocols")
    @MainActor
    func viewModelRefreshesAndCaches() async {
        let mockWeeks = [makeWeek(counts: [1, 2, 3, 4, 5, 6, 7])]
        let fetcher = StubFetcher(result: .success(mockWeeks))
        let creds = InMemoryCredentialsStore(credentials: GitHubCredentials(username: "alice", token: "tok"))
        let cache = SpySnapshotCache()
        let prefs = InMemoryPreferencesStore()

        let vm = ContributionViewModel(
            fetcher: fetcher,
            credentialsStore: creds,
            snapshotCache: cache,
            preferences: prefs
        )

        await vm.refresh()

        #expect(vm.username == "alice")
        #expect(vm.weeks == mockWeeks)
        #expect(!vm.isOffline)
        #expect(cache.savedSnapshot?.username == "alice")
        #expect(cache.savedSnapshot?.weeks == mockWeeks)
    }

    @Test("ViewModel preserves cached data and marks offline on network error")
    @MainActor
    func viewModelPreservesCacheWhenOffline() async {
        let cachedWeeks = [makeWeek(counts: [2, 2, 2, 2, 2, 2, 2])]
        let fetcher = StubFetcher(result: .failure(FetchError.httpStatus(500)))
        let creds = InMemoryCredentialsStore(credentials: GitHubCredentials(username: "alice", token: "tok"))
        let cache = SpySnapshotCache(initial: ContributionSnapshot(username: "alice", weeks: cachedWeeks, fetchedAt: Date()))
        let prefs = InMemoryPreferencesStore()

        let vm = ContributionViewModel(
            fetcher: fetcher,
            credentialsStore: creds,
            snapshotCache: cache,
            preferences: prefs
        )

        #expect(vm.weeks == cachedWeeks)
        await vm.refresh()

        #expect(vm.isOffline)
        #expect(vm.weeks == cachedWeeks)
        #expect(vm.statusMessage != nil)
    }

    @Test("Compares semantic versions and parses GitHub release payloads accurately")
    func semVerAndReleaseParsing() throws {
        #expect(SemVer.isNewer("v1.1.0", than: "1.0.0"))
        #expect(SemVer.isNewer("v2.0.0", than: "1.9.9"))
        #expect(!SemVer.isNewer("1.0.0", than: "1.0.0"))

        let json = """
        {"tag_name":"v1.1.0","html_url":"https://github.com/fahrettinaltay/sphera/releases/tag/v1.1.0","body":"Added app icon","assets":[{"name":"Sphera-v1.1.0.zip","browser_download_url":"https://github.com/fahrettinaltay/sphera/releases/download/v1.1.0/Sphera-v1.1.0.zip"}]}
        """.data(using: .utf8)!
        let parsed = try #require(UpdateChecker.parseReleaseJSON(data: json, fallbackURL: AppMetadata.releasesPageURL))
        #expect(parsed.version == "1.1.0")
        #expect(parsed.releaseNotes == "Added app icon")
        #expect(parsed.zipAssetURL?.lastPathComponent == "Sphera-v1.1.0.zip")
    }

    // MARK: - Helpers

    private func makeWeek(counts: [Int]) -> ContributionWeek {
        let days = counts.enumerated().map { idx, count in
            let date = String(format: "2026-01-%02d", idx + 1)
            return ContributionDay(id: date, date: date, weekday: idx, count: count, level: min(count, 4))
        }
        return ContributionWeek(id: "2026-01-01", firstDay: "2026-01-01", days: days)
    }
}

// MARK: - Test Doubles

private final class StubFetcher: ContributionFetching {
    let result: Result<[ContributionWeek], Error>
    init(result: Result<[ContributionWeek], Error>) { self.result = result }

    func fetch(username: String, token: String) async throws -> [ContributionWeek] {
        try result.get()
    }
}

private final class SpySnapshotCache: SnapshotCaching {
    var savedSnapshot: ContributionSnapshot?
    private let initial: ContributionSnapshot?

    init(initial: ContributionSnapshot? = nil) { self.initial = initial }
    func loadSnapshot() -> ContributionSnapshot? { initial }
    func saveSnapshot(_ snapshot: ContributionSnapshot) { savedSnapshot = snapshot }
}

private final class InMemoryPreferencesStore: PreferencesStoring {
    var themeKind: ThemeKind = .emerald
    var timeRange: TimeRange = .year
    var position: WidgetPosition = .bottomCenter
    var cardStyle: CardStyle = .glass
    var customOrigin: CGPoint?
}
