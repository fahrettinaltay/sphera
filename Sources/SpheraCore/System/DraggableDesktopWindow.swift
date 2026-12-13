import AppKit
import QuartzCore

/// Compact borderless NSWindow sized strictly to the widget bounds (eliminating full-screen compositor lag)
/// and supporting smooth, boundary-clamped free dragging across single or multiple displays.
public final class DraggableDesktopWindow: NSWindow {
    public var isMoveMode: Bool = false {
        didSet {
            if !isMoveMode && isDragging {
                isDragging = false
                NSCursor.pop()
            }
            applyInteractionMode()
        }
    }
    public var onFinishMove: (() -> Void)?
    public var onDragOriginChange: ((CGPoint) -> Void)?

    private var isDragging = false
    private var dragStartMouse: CGPoint = .zero
    private var dragStartOrigin: CGPoint = .zero

    public override var canBecomeKey: Bool { isMoveMode }
    public override var canBecomeMain: Bool { false }

    public func configureBase() {
        styleMask = [.borderless]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovableByWindowBackground = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        applyInteractionMode()
    }

    private func applyInteractionMode() {
        if isMoveMode {
            level = .floating
            ignoresMouseEvents = false
        } else {
            let desktopLevel = Int(CGWindowLevelForKey(.desktopWindow)) + 1
            level = NSWindow.Level(rawValue: desktopLevel)
            ignoresMouseEvents = true
        }
    }

    public override func sendEvent(_ event: NSEvent) {
        if isMoveMode {
            switch event.type {
            case .leftMouseDown:
                // Keep the top floating "Done" pill interactive for SwiftUI
                let loc = event.locationInWindow
                let inTopBanner = loc.y >= frame.height - 36 && abs(loc.x - frame.width / 2) <= 135
                if !inTopBanner {
                    isDragging = true
                    dragStartMouse = NSEvent.mouseLocation
                    dragStartOrigin = frame.origin
                    NSCursor.closedHand.push()
                    makeKey()
                    return
                }

            case .leftMouseDragged where isDragging:
                let currentMouse = NSEvent.mouseLocation
                let rawOrigin = CGPoint(
                    x: dragStartOrigin.x + (currentMouse.x - dragStartMouse.x),
                    y: dragStartOrigin.y + (currentMouse.y - dragStartMouse.y)
                )
                let clamped = ScreenBoundsHelper.clampDuringDrag(
                    origin: rawOrigin,
                    size: frame.size,
                    mouseLocation: currentMouse
                )
                setFrameOrigin(clamped)
                onDragOriginChange?(clamped)
                return

            case .leftMouseUp where isDragging:
                isDragging = false
                NSCursor.pop()
                let settled = ScreenBoundsHelper.clampToSingleScreen(origin: frame.origin, size: frame.size)
                if hypot(settled.x - frame.origin.x, settled.y - frame.origin.y) > 0.5 {
                    let target = NSRect(origin: settled, size: frame.size)
                    NSAnimationContext.runAnimationGroup { ctx in
                        ctx.duration = 0.20
                        ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
                        ctx.allowsImplicitAnimation = true
                        self.animator().setFrame(target, display: true)
                    }
                }
                onDragOriginChange?(settled)
                return

            default:
                break
            }
        }
        super.sendEvent(event)
    }

    public override func keyDown(with event: NSEvent) {
        if isMoveMode && (event.keyCode == 53 || event.keyCode == 36) {
            onFinishMove?()
            return
        }
        super.keyDown(with: event)
    }
}
