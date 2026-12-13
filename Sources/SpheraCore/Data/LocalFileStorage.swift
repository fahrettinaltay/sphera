import Foundation

/// Persists GitHub credentials (0600 permissions) and offline contribution snapshots under Application Support.
public final class LocalFileStorage: CredentialsStoring, SnapshotCaching {
    private let fileManager: FileManager
    private let appSupportDir: URL
    private let credentialsURL: URL
    private let cacheURL: URL

    public init(directory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let directory {
            self.appSupportDir = directory
        } else {
            let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
            self.appSupportDir = base.appendingPathComponent("Sphera", isDirectory: true)
        }
        self.credentialsURL = appSupportDir.appendingPathComponent("config.json")
        self.cacheURL = appSupportDir.appendingPathComponent("cache.json")
        try? fileManager.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
    }

    public func loadCredentials() -> GitHubCredentials? {
        if let data = try? Data(contentsOf: credentialsURL),
           let creds = try? JSONDecoder().decode(GitHubCredentials.self, from: data),
           !creds.username.isEmpty, !creds.token.isEmpty {
            return creds
        }

        // Fallback to environment variables and persist for future LaunchAgent runs
        let env = ProcessInfo.processInfo.environment
        if let username = env["GH_USERNAME"], !username.isEmpty,
           let token = env["GH_TOKEN"], !token.isEmpty {
            let creds = GitHubCredentials(username: username, token: token)
            try? saveCredentials(creds)
            return creds
        }

        return nil
    }

    public func saveCredentials(_ credentials: GitHubCredentials) throws {
        try fileManager.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        let data = try encoder.encode(credentials)
        try data.write(to: credentialsURL, options: [.atomic])
        try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: credentialsURL.path)
    }

    public func loadSnapshot() -> ContributionSnapshot? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        return try? JSONDecoder().decode(ContributionSnapshot.self, from: data)
    }

    public func saveSnapshot(_ snapshot: ContributionSnapshot) {
        try? fileManager.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: cacheURL, options: [.atomic])
        }
    }
}
