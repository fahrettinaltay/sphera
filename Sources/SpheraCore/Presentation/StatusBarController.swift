import AppKit

/// Manages the native macOS menu bar status item and dropdown actions.
@MainActor
public final class StatusBarController: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let viewModel: ContributionViewModel
    private let loginItem: LoginItemManaging
    private let updateChecker: UpdateChecker
    private let onSelectPresetPosition: (WidgetPosition) -> Void
    private let onConfigure: () -> Void
    private let onQuit: () -> Void

    public init(
        viewModel: ContributionViewModel,
        loginItem: LoginItemManaging,
        updateChecker: UpdateChecker? = nil,
        onSelectPresetPosition: @escaping (WidgetPosition) -> Void,
        onConfigure: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.loginItem = loginItem
        self.updateChecker = updateChecker ?? UpdateChecker()
        self.onSelectPresetPosition = onSelectPresetPosition
        self.onConfigure = onConfigure
        self.onQuit = onQuit
        super.init()
    }

    public func setup() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(
                systemSymbolName: "square.grid.3x3.fill",
                accessibilityDescription: "Sphera"
            )
        }

        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        self.statusItem = item
        rebuildMenu(menu)
    }

    public func menuWillOpen(_ menu: NSMenu) {
        rebuildMenu(menu)
    }

    private func rebuildMenu(_ menu: NSMenu) {
        menu.removeAllItems()

        let statusTitle: String
        if !viewModel.hasCredentials {
            statusTitle = "Sphera · Setup Required"
        } else if viewModel.isSyncing {
            statusTitle = "@\(viewModel.username) · Syncing…"
        } else if let err = viewModel.statusMessage {
            statusTitle = "@\(viewModel.username) · \(err)"
        } else if let updated = viewModel.lastUpdated {
            statusTitle = "@\(viewModel.username) · Synced \(CalendarFormatter.formattedTime(updated))"
        } else {
            statusTitle = "@\(viewModel.username)"
        }

        let brandItem = NSMenuItem(title: AppMetadata.brandTitle, action: #selector(handleOpenGitHub), keyEquivalent: "")
        brandItem.target = self
        menu.addItem(brandItem)

        let headerItem = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)
        menu.addItem(.separator())

        let refreshItem = NSMenuItem(title: "Refresh Now", action: #selector(handleRefresh), keyEquivalent: "r")
        refreshItem.target = self
        refreshItem.isEnabled = viewModel.hasCredentials
        menu.addItem(refreshItem)

        let moveTitle = viewModel.isMoveMode ? "Lock Position" : "Move Widget (Drag Freely)"
        let moveItem = NSMenuItem(title: moveTitle, action: #selector(toggleMoveMode), keyEquivalent: "m")
        moveItem.target = self
        moveItem.state = viewModel.isMoveMode ? .on : .off
        moveItem.isEnabled = !viewModel.weeks.isEmpty
        menu.addItem(moveItem)

        menu.addItem(.separator())

        menu.addItem(submenuItem(title: "Time Range") { sub in
            for range in TimeRange.allCases {
                let item = NSMenuItem(title: range.displayName, action: #selector(selectTimeRange(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = range.rawValue
                item.state = viewModel.timeRange == range ? .on : .off
                sub.addItem(item)
            }
        })

        menu.addItem(submenuItem(title: "Snap Position") { sub in
            let isCustom = viewModel.customOrigin != nil
            if isCustom {
                let customLabel = NSMenuItem(title: "Custom (Dragged)", action: nil, keyEquivalent: "")
                customLabel.isEnabled = false
                customLabel.state = .on
                sub.addItem(customLabel)
                sub.addItem(.separator())
            }
            for pos in WidgetPosition.allCases {
                let item = NSMenuItem(title: pos.displayName, action: #selector(selectPosition(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = pos.rawValue
                item.state = (!isCustom && viewModel.position == pos) ? .on : .off
                sub.addItem(item)
            }
        })

        menu.addItem(submenuItem(title: "Theme") { sub in
            for theme in ThemeKind.allCases {
                let item = NSMenuItem(title: theme.displayName, action: #selector(selectTheme(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = theme.rawValue
                item.state = viewModel.themeKind == theme ? .on : .off
                sub.addItem(item)
            }
        })

        menu.addItem(submenuItem(title: "Card Style") { sub in
            for style in CardStyle.allCases {
                let item = NSMenuItem(title: style.displayName, action: #selector(selectCardStyle(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = style.rawValue
                item.state = viewModel.cardStyle == style ? .on : .off
                sub.addItem(item)
            }
        })

        menu.addItem(.separator())

        let launchItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchItem.target = self
        launchItem.state = loginItem.isEnabled ? .on : .off
        menu.addItem(launchItem)

        let configTitle = viewModel.hasCredentials ? "GitHub Settings…" : "Connect GitHub…"
        let configItem = NSMenuItem(title: configTitle, action: #selector(handleConfigure), keyEquivalent: ",")
        configItem.target = self
        menu.addItem(configItem)

        menu.addItem(.separator())

        let updateTitle = updateChecker.availableUpdate.map { "✨ Update Available (\($0.tagName))…" } ?? "Check for Updates…"
        let updateItem = NSMenuItem(title: updateTitle, action: #selector(handleCheckUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(updateItem)

        let sponsorItem = NSMenuItem(title: "💖 Sponsor on GitHub", action: #selector(handleOpenSponsors), keyEquivalent: "")
        sponsorItem.target = self
        menu.addItem(sponsorItem)

        let supportItem = NSMenuItem(title: "☕ Buy Me a Coffee", action: #selector(handleOpenSupport), keyEquivalent: "")
        supportItem.target = self
        menu.addItem(supportItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit Sphera", action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    private func submenuItem(title: String, build: (NSMenu) -> Void) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu(title: title)
        build(sub)
        parent.submenu = sub
        return parent
    }

    @objc private func handleOpenGitHub() {
        NSWorkspace.shared.open(AppMetadata.githubRepoURL)
    }

    @objc private func handleCheckUpdates() {
        updateChecker.checkForUpdates(userInitiated: true)
    }

    @objc private func handleOpenSponsors() {
        NSWorkspace.shared.open(AppMetadata.githubSponsorsURL)
    }

    @objc private func handleOpenSupport() {
        NSWorkspace.shared.open(AppMetadata.buyMeACoffeeURL)
    }

    @objc private func handleRefresh() {
        viewModel.refreshNow()
    }

    @objc private func toggleMoveMode() {
        viewModel.isMoveMode.toggle()
    }

    @objc private func selectTimeRange(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let range = TimeRange(rawValue: raw) else { return }
        viewModel.timeRange = range
    }

    @objc private func selectPosition(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let pos = WidgetPosition(rawValue: raw) else { return }
        onSelectPresetPosition(pos)
    }

    @objc private func selectTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let theme = ThemeKind(rawValue: raw) else { return }
        viewModel.themeKind = theme
    }

    @objc private func selectCardStyle(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let style = CardStyle(rawValue: raw) else { return }
        viewModel.cardStyle = style
    }

    @objc private func toggleLaunchAtLogin() {
        loginItem.setEnabled(!loginItem.isEnabled)
    }

    @objc private func handleConfigure() {
        onConfigure()
    }

    @objc private func handleQuit() {
        onQuit()
    }
}
