import AppKit

/// Pure value representation of an NSScreen's geometry for testable multi-monitor clamping.
public struct ScreenGeometry: Equatable, Sendable {
    public let frame: CGRect
    public let visibleFrame: CGRect

    public init(frame: CGRect, visibleFrame: CGRect) {
        self.frame = frame
        self.visibleFrame = visibleFrame
    }
}

/// Keeps the widget strictly inside visible desktop bounds while allowing seamless dragging across connected monitors.
public enum ScreenBoundsHelper {
    /// Clamps a window origin live during dragging against active macOS displays.
    @MainActor
    public static func clampDuringDrag(
        origin: CGPoint,
        size: CGSize,
        mouseLocation: CGPoint,
        edgeMargin: CGFloat = DesktopHeatmapView.outerShadowInset
    ) -> CGPoint {
        let screens = NSScreen.screens.map { ScreenGeometry(frame: $0.frame, visibleFrame: $0.visibleFrame) }
        return clampDuringDrag(origin: origin, size: size, mouseLocation: mouseLocation, screens: screens, edgeMargin: edgeMargin)
    }

    /// Clamps a window origin strictly inside a single macOS display.
    @MainActor
    public static func clampToSingleScreen(
        origin: CGPoint,
        size: CGSize,
        edgeMargin: CGFloat = DesktopHeatmapView.outerShadowInset
    ) -> CGPoint {
        let screens = NSScreen.screens.map { ScreenGeometry(frame: $0.frame, visibleFrame: $0.visibleFrame) }
        return clampToSingleScreen(origin: origin, size: size, screens: screens, edgeMargin: edgeMargin)
    }

    /// Pure testable implementation of multi-monitor live drag clamping.
    public static func clampDuringDrag(
        origin: CGPoint,
        size: CGSize,
        mouseLocation: CGPoint,
        screens: [ScreenGeometry],
        edgeMargin: CGFloat
    ) -> CGPoint {
        guard !screens.isEmpty else { return origin }

        let activeIndex = screens.firstIndex(where: { $0.frame.contains(mouseLocation) })
            ?? bestScreenIndex(for: CGRect(origin: origin, size: size), in: screens)
        let activeScreen = screens[activeIndex]
        let af = activeScreen.frame
        let vf = activeScreen.visibleFrame

        let unionVisible = screens.dropFirst().reduce(screens[0].visibleFrame) { $0.union($1.visibleFrame) }

        let hasLeftNeighbor = screens.enumerated().contains { idx, other in
            idx != activeIndex
                && other.frame.maxX <= af.minX + 4
                && other.frame.maxY > af.minY && other.frame.minY < af.maxY
        }
        let hasRightNeighbor = screens.enumerated().contains { idx, other in
            idx != activeIndex
                && other.frame.minX >= af.maxX - 4
                && other.frame.maxY > af.minY && other.frame.minY < af.maxY
        }
        let hasBottomNeighbor = screens.enumerated().contains { idx, other in
            idx != activeIndex
                && other.frame.maxY <= af.minY + 4
                && other.frame.maxX > af.minX && other.frame.minX < af.maxX
        }
        let hasTopNeighbor = screens.enumerated().contains { idx, other in
            idx != activeIndex
                && other.frame.minY >= af.maxY - 4
                && other.frame.maxX > af.minX && other.frame.minX < af.maxX
        }

        let minX = (hasLeftNeighbor ? unionVisible.minX : vf.minX) - edgeMargin
        let maxX = (hasRightNeighbor ? unionVisible.maxX : vf.maxX) - size.width + edgeMargin
        let minY = (hasBottomNeighbor ? unionVisible.minY : vf.minY) - edgeMargin
        let maxY = (hasTopNeighbor ? unionVisible.maxY : vf.maxY) - size.height + edgeMargin

        return CGPoint(
            x: min(max(origin.x, minX), max(minX, maxX)),
            y: min(max(origin.y, minY), max(minY, maxY))
        )
    }

    /// Pure testable implementation of single-screen settle clamping.
    public static func clampToSingleScreen(
        origin: CGPoint,
        size: CGSize,
        screens: [ScreenGeometry],
        edgeMargin: CGFloat
    ) -> CGPoint {
        guard !screens.isEmpty else { return origin }

        let idx = bestScreenIndex(for: CGRect(origin: origin, size: size), in: screens)
        let vf = screens[idx].visibleFrame

        let minX = vf.minX - edgeMargin
        let maxX = max(minX, vf.maxX - size.width + edgeMargin)
        let minY = vf.minY - edgeMargin
        let maxY = max(minY, vf.maxY - size.height + edgeMargin)

        return CGPoint(
            x: min(max(origin.x, minX), maxX),
            y: min(max(origin.y, minY), maxY)
        )
    }

    private static func bestScreenIndex(for rect: CGRect, in screens: [ScreenGeometry]) -> Int {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        if let containing = screens.firstIndex(where: { $0.frame.contains(center) }) {
            return containing
        }
        var bestIdx = 0
        var bestArea: CGFloat = -1
        for (idx, screen) in screens.enumerated() {
            let overlap = rect.intersection(screen.frame)
            let area = overlap.isNull ? 0 : overlap.width * overlap.height
            if area > bestArea {
                bestArea = area
                bestIdx = idx
            }
        }
        return bestIdx
    }
}
