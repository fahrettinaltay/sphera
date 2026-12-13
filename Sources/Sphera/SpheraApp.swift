import AppKit
import SpheraCore

/// Composition Root — wires concrete implementations to domain protocols (Dependency Inversion Principle).
@main
struct SpheraApp {
    @MainActor
    static func main() {
        let isDemo = CommandLine.arguments.contains("--demo")
        let app = NSApplication.shared
        // Run silently as a menu bar + desktop wallpaper agent (hidden from Dock and Cmd+Tab)
        app.setActivationPolicy(.accessory)

        let fetcher: ContributionFetching
        let credentialsStore: CredentialsStoring
        let snapshotCache: SnapshotCaching

        if isDemo {
            fetcher = DemoContributionFetcher()
            credentialsStore = InMemoryCredentialsStore(
                credentials: GitHubCredentials(username: "preview", token: "demo")
            )
            snapshotCache = NoOpSnapshotCache()
        } else {
            let fileStorage = LocalFileStorage()
            fetcher = GitHubGraphQLFetcher()
            credentialsStore = fileStorage
            snapshotCache = fileStorage
        }

        let viewModel = ContributionViewModel(
            fetcher: fetcher,
            credentialsStore: credentialsStore,
            snapshotCache: snapshotCache,
            preferences: UserDefaultsPreferencesStore()
        )
        let delegate = AppDelegate(
            viewModel: viewModel,
            loginItem: LaunchAgentManager()
        )

        app.delegate = delegate
        app.run()
    }
}
