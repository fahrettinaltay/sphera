import Foundation

/// Manages the macOS LaunchAgent plist (`~/Library/LaunchAgents/com.sphera.app.plist`) for login auto-start.
public final class LaunchAgentManager: LoginItemManaging {
    public static let label = "com.sphera.app"
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    private var launchAgentsDir: URL {
        URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }

    private var plistURL: URL {
        launchAgentsDir.appendingPathComponent("\(Self.label).plist")
    }

    public var isEnabled: Bool {
        fileManager.fileExists(atPath: plistURL.path)
    }

    public func setEnabled(_ enabled: Bool) {
        if enabled {
            enable()
        } else {
            try? fileManager.removeItem(at: plistURL)
        }
    }

    private func enable() {
        try? fileManager.createDirectory(at: launchAgentsDir, withIntermediateDirectories: true)
        let executablePath = resolvedExecutablePath()
        let logsDir = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Logs/Sphera", isDirectory: true)
        try? fileManager.createDirectory(at: logsDir, withIntermediateDirectories: true)

        let plist: [String: Any] = [
            "Label": Self.label,
            "ProgramArguments": [executablePath],
            "RunAtLoad": true,
            "KeepAlive": ["SuccessfulExit": false],
            "ProcessType": "Interactive",
            "StandardErrorPath": logsDir.appendingPathComponent("stderr.log").path,
            "StandardOutPath": logsDir.appendingPathComponent("stdout.log").path
        ]

        if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
            try? data.write(to: plistURL, options: [.atomic])
        }
    }

    private func resolvedExecutablePath() -> String {
        if let bundleExec = Bundle.main.executablePath, !bundleExec.isEmpty {
            return URL(fileURLWithPath: bundleExec).resolvingSymlinksInPath().path
        }
        let arg0 = ProcessInfo.processInfo.arguments.first ?? ""
        return URL(fileURLWithPath: arg0).resolvingSymlinksInPath().path
    }
}
