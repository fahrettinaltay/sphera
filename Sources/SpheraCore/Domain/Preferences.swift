import CoreGraphics
import Foundation

public enum ThemeKind: String, CaseIterable, Identifiable, Sendable {
    case emerald
    case ocean
    case sunset
    case orchid
    case mono

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .emerald: return "GitHub Emerald"
        case .ocean: return "Ocean Cyan"
        case .sunset: return "Sunset Amber"
        case .orchid: return "Orchid Purple"
        case .mono: return "Monochrome Ice"
        }
    }
}

public enum TimeRange: String, CaseIterable, Identifiable, Sendable {
    case year
    case halfYear
    case quarter

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .year: return "Last 12 Months"
        case .halfYear: return "Last 6 Months"
        case .quarter: return "Last 3 Months"
        }
    }

    public var shortLabel: String {
        switch self {
        case .year: return "12 months"
        case .halfYear: return "6 months"
        case .quarter: return "3 months"
        }
    }

    public var maxWeeks: Int {
        switch self {
        case .year: return 53
        case .halfYear: return 26
        case .quarter: return 13
        }
    }

    public var cellSize: CGFloat {
        switch self {
        case .year: return 10.0
        case .halfYear: return 12.0
        case .quarter: return 14.0
        }
    }

    public var cellSpacing: CGFloat {
        switch self {
        case .year: return 3.0
        case .halfYear: return 3.5
        case .quarter: return 4.0
        }
    }
}

public enum WidgetPosition: String, CaseIterable, Identifiable, Sendable {
    case bottomCenter
    case topCenter
    case bottomRight
    case bottomLeft
    case topRight
    case topLeft
    case center

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .bottomCenter: return "Bottom Center"
        case .topCenter: return "Top Center"
        case .bottomRight: return "Bottom Right"
        case .bottomLeft: return "Bottom Left"
        case .topRight: return "Top Right"
        case .topLeft: return "Top Left"
        case .center: return "Center"
        }
    }

    public func origin(for windowSize: CGSize, in visibleFrame: CGRect, inset: CGFloat = 8) -> CGPoint {
        switch self {
        case .bottomCenter:
            return CGPoint(x: visibleFrame.midX - windowSize.width / 2, y: visibleFrame.minY + inset)
        case .topCenter:
            return CGPoint(x: visibleFrame.midX - windowSize.width / 2, y: visibleFrame.maxY - windowSize.height - inset)
        case .bottomRight:
            return CGPoint(x: visibleFrame.maxX - windowSize.width - inset, y: visibleFrame.minY + inset)
        case .bottomLeft:
            return CGPoint(x: visibleFrame.minX + inset, y: visibleFrame.minY + inset)
        case .topRight:
            return CGPoint(x: visibleFrame.maxX - windowSize.width - inset, y: visibleFrame.maxY - windowSize.height - inset)
        case .topLeft:
            return CGPoint(x: visibleFrame.minX + inset, y: visibleFrame.maxY - windowSize.height - inset)
        case .center:
            return CGPoint(x: visibleFrame.midX - windowSize.width / 2, y: visibleFrame.midY - windowSize.height / 2)
        }
    }
}

public enum CardStyle: String, CaseIterable, Identifiable, Sendable {
    case glass
    case matte
    case minimal

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .glass: return "Frosted Glass"
        case .matte: return "Dark Matte"
        case .minimal: return "Minimal Floating"
        }
    }
}
