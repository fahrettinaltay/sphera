import CoreGraphics
import Foundation

/// Presentation state holder strictly depending on domain protocols (SRP & Dependency Inversion).
@MainActor
public final class ContributionViewModel: ObservableObject {
    @Published public private(set) var weeks: [ContributionWeek] = []
    @Published public private(set) var username: String = ""
    @Published public private(set) var lastUpdated: Date?
    @Published public private(set) var isSyncing: Bool = false
    @Published public private(set) var isOffline: Bool = false
    @Published public private(set) var statusMessage: String?

    @Published public var isMoveMode: Bool = false {
        didSet { onMoveModeChange?(isMoveMode) }
    }

    @Published public var themeKind: ThemeKind {
        didSet { preferences.themeKind = themeKind }
    }
    @Published public var timeRange: TimeRange {
        didSet {
            preferences.timeRange = timeRange
            onLayoutChange?()
        }
    }
    @Published public var position: WidgetPosition {
        didSet { preferences.position = position }
    }
    @Published public var cardStyle: CardStyle {
        didSet { preferences.cardStyle = cardStyle }
    }

    private let fetcher: ContributionFetching
    private let credentialsStore: CredentialsStoring
    private let snapshotCache: SnapshotCaching
    private let preferences: PreferencesStoring
    private var credentials: GitHubCredentials?
    private var refreshTimer: Timer?

    public var onLayoutChange: (() -> Void)?
    public var onMoveModeChange: ((Bool) -> Void)?

    public var hasCredentials: Bool { credentials != nil }

    public var customOrigin: CGPoint? {
        get { preferences.customOrigin }
        set { preferences.customOrigin = newValue }
    }

    public var displayedWeeks: [ContributionWeek] {
        Array(weeks.suffix(timeRange.maxWeeks))
    }

    public var stats: ContributionStats {
        ContributionStats.compute(displayedWeeks: displayedWeeks, allWeeks: weeks)
    }

    public init(
        fetcher: ContributionFetching,
        credentialsStore: CredentialsStoring,
        snapshotCache: SnapshotCaching,
        preferences: PreferencesStoring
    ) {
        self.fetcher = fetcher
        self.credentialsStore = credentialsStore
        self.snapshotCache = snapshotCache
        self.preferences = preferences

        self.themeKind = preferences.themeKind
        self.timeRange = preferences.timeRange
        self.position = preferences.position
        self.cardStyle = preferences.cardStyle

        self.credentials = credentialsStore.loadCredentials()
        if let creds = credentials {
            self.username = creds.username
        }

        if let cached = snapshotCache.loadSnapshot(),
           credentials == nil || cached.username.lowercased() == credentials?.username.lowercased() {
            self.weeks = cached.weeks
            self.username = cached.username
            self.lastUpdated = cached.fetchedAt
        }
    }

    public func startPolling(interval: TimeInterval = 1800) {
        if hasCredentials {
            Task { await refresh() }
        }
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refresh()
            }
        }
    }

    public func updateCredentials(username: String, token: String) {
        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedToken = trimmedToken.isEmpty ? (credentials?.token ?? "") : trimmedToken
        guard !trimmedUser.isEmpty, !resolvedToken.isEmpty else { return }

        let newCreds = GitHubCredentials(username: trimmedUser, token: resolvedToken)
        do {
            try credentialsStore.saveCredentials(newCreds)
            self.credentials = newCreds
            self.username = newCreds.username
            self.statusMessage = nil
            Task { await refresh() }
        } catch {
            self.statusMessage = "Failed to save config"
            fputs("Failed to save credentials: \(error.localizedDescription)\n", stderr)
        }
    }

    public func refreshNow() {
        Task { await refresh() }
    }

    public func refresh() async {
        guard let creds = credentials else {
            self.statusMessage = "GitHub account not configured"
            return
        }

        isSyncing = true

        do {
            let fetchedWeeks = try await fetcher.fetch(username: creds.username, token: creds.token)
            let now = Date()
            self.weeks = fetchedWeeks
            self.username = creds.username
            self.lastUpdated = now
            self.isOffline = false
            self.statusMessage = nil

            snapshotCache.saveSnapshot(
                ContributionSnapshot(username: creds.username, weeks: fetchedWeeks, fetchedAt: now)
            )
            onLayoutChange?()
        } catch {
            self.isOffline = true
            self.statusMessage = error.localizedDescription
            fputs("Failed to refresh contributions: \(error.localizedDescription)\n", stderr)
        }

        isSyncing = false
    }
}
