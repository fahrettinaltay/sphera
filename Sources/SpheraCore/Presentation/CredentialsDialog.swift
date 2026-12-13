import AppKit

/// Native macOS onboarding and settings dialog with guided GitHub Personal Access Token creation.
@MainActor
public enum CredentialsDialog {
    /// Pre-filled GitHub Classic PAT creation URL with minimal read-only `read:user` scope.
    public nonisolated static let tokenCreationURL = URL(
        string: "https://github.com/settings/tokens/new?description=Sphera&scopes=read:user"
    )!

    public static func prompt(currentUsername: String, hasExistingToken: Bool) -> (username: String, token: String)? {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = hasExistingToken ? "GitHub Settings" : "Welcome to Sphera"
        alert.informativeText = """
        Connect your GitHub account to display your live contribution graph on your desktop wallpaper.

        How to get a token (15 seconds):
        1. Click "Open GitHub Token Page" below (pre-filled with read:user).
        2. Click "Generate token" (optional: also check "repo" to include private commits).
        3. Copy the ghp_… token and paste it here.

        Your token stays 100% local on your Mac (0600 permissions) and never leaves your device.
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")

        let helper = TokenPageOpener()
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 340, height: 132))

        let openButton = NSButton(
            title: "Open GitHub Token Page ↗",
            target: helper,
            action: #selector(TokenPageOpener.openTokenPage)
        )
        openButton.bezelStyle = .rounded
        openButton.controlSize = .small
        openButton.frame = NSRect(x: 0, y: 106, width: 190, height: 22)

        let userLabel = NSTextField(labelWithString: "GitHub Username")
        userLabel.font = .systemFont(ofSize: 11, weight: .medium)
        userLabel.frame = NSRect(x: 0, y: 78, width: 340, height: 16)

        let userField = NSTextField(frame: NSRect(x: 0, y: 52, width: 340, height: 24))
        userField.placeholderString = "octocat"
        userField.stringValue = currentUsername

        let tokenLabel = NSTextField(labelWithString: "Personal Access Token (read:user)")
        tokenLabel.font = .systemFont(ofSize: 11, weight: .medium)
        tokenLabel.frame = NSRect(x: 0, y: 26, width: 340, height: 16)

        let tokenField = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 340, height: 24))
        tokenField.placeholderString = hasExistingToken ? "Leave blank to keep existing token" : "ghp_..."

        container.addSubview(openButton)
        container.addSubview(userLabel)
        container.addSubview(userField)
        container.addSubview(tokenLabel)
        container.addSubview(tokenField)

        alert.accessoryView = container
        alert.window.initialFirstResponder = currentUsername.isEmpty ? userField : tokenField

        // Keep helper alive for the duration of the modal alert
        let response = withExtendedLifetime(helper) {
            alert.runModal()
        }
        guard response == .alertFirstButtonReturn else { return nil }

        let username = userField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let token = tokenField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !username.isEmpty else { return nil }
        guard !token.isEmpty || hasExistingToken else { return nil }

        return (username, token)
    }

    private final class TokenPageOpener: NSObject {
        @objc func openTokenPage() {
            NSWorkspace.shared.open(CredentialsDialog.tokenCreationURL)
        }
    }
}
