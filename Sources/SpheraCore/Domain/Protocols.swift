import CoreGraphics
import SwiftUI

/// Fetches contribution calendar weeks from a data source (GitHub API, demo generator, or mock).
public protocol ContributionFetching: Sendable {
    func fetch(username: String, token: String) async throws -> [ContributionWeek]
}

/// Maps contribution intensity levels (0...4) to theme colors (Open/Closed Principle).
public protocol ColorThemeProviding {
    var accentColor: Color { get }
    func color(for level: Int) -> Color
}

/// Loads and persists user credentials (Interface Segregation Principle).
public protocol CredentialsStoring {
    func loadCredentials() -> GitHubCredentials?
    func saveCredentials(_ credentials: GitHubCredentials) throws
}

/// Loads and persists the last fetched contribution snapshot for instant offline startup.
public protocol SnapshotCaching {
    func loadSnapshot() -> ContributionSnapshot?
    func saveSnapshot(_ snapshot: ContributionSnapshot)
}

/// Persists visual and layout preferences (Dependency Inversion Principle).
public protocol PreferencesStoring: AnyObject {
    var themeKind: ThemeKind { get set }
    var timeRange: TimeRange { get set }
    var position: WidgetPosition { get set }
    var cardStyle: CardStyle { get set }
    var customOrigin: CGPoint? { get set }
}

/// Manages automatic launch at user login (e.g., macOS LaunchAgent).
public protocol LoginItemManaging {
    var isEnabled: Bool { get }
    func setEnabled(_ enabled: Bool)
}
