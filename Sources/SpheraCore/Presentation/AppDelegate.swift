import AppKit
import QuartzCore
import SwiftUI

/// Coordinates the desktop window lifecycle, smooth glide animations, and system sleep/screen observers.
@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: DraggableDesktopWindow?
    private var hostingView: NSHostingView<DesktopHeatmapView>?
    private let viewModel: ContributionViewModel
    private let loginItem: LoginItemManaging
    private let updateChecker: UpdateChecker
    private var statusBarController: StatusBarController?

    public init(
        viewModel: ContributionViewModel,
        loginItem: LoginItemManaging,
        updateChecker: UpdateChecker? = nil
    ) {
        self.viewModel = viewModel
        self.loginItem = loginItem
        self.updateChecker = updateChecker ?? UpdateChecker()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        setupDesktopWindow()
        wireViewModelCallbacks()
        setupObservers()

        let controller = StatusBarController(
            viewModel: viewModel,
            loginItem: loginItem,
            updateChecker: updateChecker,
            onSelectPresetPosition: { [weak self] preset in
                self?.snapToPreset(preset)
            },
            onConfigure: { [weak self] in self?.openCredentialsDialog() },
            onQuit: { NSApplication.shared.terminate(nil) }
        )
        controller.setup()
        self.statusBarController = controller
        updateChecker.startPeriodicChecks()

        if !viewModel.weeks.isEmpty {
            updateWindowFrame(preserveCenterIfCustom: false, animated: false)
        }

        if viewModel.hasCredentials {
            viewModel.startPolling()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.openCredentialsDialog()
            }
        }
    }

    private func setupDesktopWindow() {
        let initialSize = DesktopHeatmapView.estimatedWindowSize(
            weekCount: max(viewModel.displayedWeeks.count, viewModel.timeRange.maxWeeks),
            range: viewModel.timeRange
        )
        let window = DraggableDesktopWindow(
            contentRect: NSRect(origin: .zero, size: initialSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.configureBase()
        window.delegate = self
        window.alphaValue = 1.0
        window.onFinishMove = { [weak self] in
            self?.viewModel.isMoveMode = false
        }
        window.onDragOriginChange = { [weak self] newOrigin in
            self?.viewModel.customOrigin = newOrigin
        }

        let hosting = NSHostingView(rootView: DesktopHeatmapView(viewModel: viewModel))
        hosting.frame = NSRect(origin: .zero, size: initialSize)
        hosting.autoresizingMask = [.width, .height]
        window.contentView = hosting

        self.window = window
        self.hostingView = hosting
    }

    private func wireViewModelCallbacks() {
        viewModel.onLayoutChange = { [weak self] in
            DispatchQueue.main.async {
                let isAlreadyVisible = self?.window?.isVisible ?? false
                self?.updateWindowFrame(preserveCenterIfCustom: true, animated: isAlreadyVisible)
            }
        }

        viewModel.onMoveModeChange = { [weak self] enabled in
            guard let self, let window = self.window else { return }
            window.isMoveMode = enabled
            if enabled {
                NSApp.activate(ignoringOtherApps: true)
                window.makeKeyAndOrderFront(nil)
            } else {
                let settled = ScreenBoundsHelper.clampToSingleScreen(origin: window.frame.origin, size: window.frame.size)
                if hypot(settled.x - window.frame.origin.x, settled.y - window.frame.origin.y) > 0.5 {
                    self.viewModel.customOrigin = settled
                    self.applyFrame(NSRect(origin: settled, size: window.frame.size), animated: true)
                }
                window.orderFrontRegardless()
            }
        }
    }

    private func setupObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(handleSystemWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    private func snapToPreset(_ preset: WidgetPosition) {
        viewModel.position = preset
        viewModel.customOrigin = nil
        updateWindowFrame(preserveCenterIfCustom: false, animated: true)
    }

    private func updateWindowFrame(preserveCenterIfCustom: Bool, animated: Bool) {
        guard let window, let hostingView else { return }
        guard !viewModel.weeks.isEmpty else {
            window.orderOut(nil)
            return
        }

        let estimated = DesktopHeatmapView.estimatedWindowSize(
            weekCount: viewModel.displayedWeeks.count,
            range: viewModel.timeRange
        )
        hostingView.frame = NSRect(origin: .zero, size: estimated)
        hostingView.layoutSubtreeIfNeeded()
        let fitted = hostingView.fittingSize
        let size = CGSize(
            width: fitted.width > 100 ? ceil(fitted.width) : estimated.width,
            height: fitted.height > 100 ? ceil(fitted.height) : estimated.height
        )

        let oldFrame = window.frame
        let targetOrigin: CGPoint

        if let saved = viewModel.customOrigin {
            let candidate: CGPoint
            if preserveCenterIfCustom && oldFrame.width > 100 && oldFrame.height > 100 {
                candidate = CGPoint(
                    x: oldFrame.midX - size.width / 2,
                    y: oldFrame.midY - size.height / 2
                )
            } else {
                candidate = saved
            }
            targetOrigin = ScreenBoundsHelper.clampToSingleScreen(origin: candidate, size: size)
            viewModel.customOrigin = targetOrigin
        } else {
            let primary = NSScreen.screens.first ?? NSScreen.main
            let vf = primary?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            targetOrigin = viewModel.position.origin(for: size, in: vf)
        }

        let targetFrame = NSRect(origin: targetOrigin, size: size)
        let shouldAnimate = animated && window.isVisible && (
            hypot(targetFrame.origin.x - oldFrame.origin.x, targetFrame.origin.y - oldFrame.origin.y) > 0.5 ||
            abs(targetFrame.width - oldFrame.width) > 0.5 ||
            abs(targetFrame.height - oldFrame.height) > 0.5
        )

        applyFrame(targetFrame, animated: shouldAnimate)
        window.orderFrontRegardless()
    }

    private func applyFrame(_ targetFrame: NSRect, animated: Bool) {
        guard let window, let hostingView else { return }
        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.28
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
                ctx.allowsImplicitAnimation = true
                window.animator().setFrame(targetFrame, display: true)
            }, completionHandler: { [weak self] in
                Task { @MainActor in
                    self?.hostingView?.frame = NSRect(origin: .zero, size: targetFrame.size)
                }
            })
        } else {
            window.setFrame(targetFrame, display: true)
            hostingView.frame = NSRect(origin: .zero, size: targetFrame.size)
        }
    }

    @objc private func handleScreenParametersChanged() {
        updateWindowFrame(preserveCenterIfCustom: false, animated: false)
    }

    @objc private func handleSystemWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.viewModel.refreshNow()
        }
    }

    private func openCredentialsDialog() {
        if let result = CredentialsDialog.prompt(
            currentUsername: viewModel.username,
            hasExistingToken: viewModel.hasCredentials
        ) {
            viewModel.updateCredentials(username: result.username, token: result.token)
            viewModel.startPolling()
        }
    }
}
