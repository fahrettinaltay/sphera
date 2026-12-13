import CoreGraphics
import Foundation

/// Persists UI and layout preferences in UserDefaults.
public final class UserDefaultsPreferencesStore: PreferencesStoring {
    private let defaults: UserDefaults

    private enum Keys {
        static let theme = "Sphera.theme"
        static let timeRange = "Sphera.timeRange"
        static let position = "Sphera.position"
        static let cardStyle = "Sphera.cardStyle"
        static let hasCustomOrigin = "Sphera.hasCustomOrigin"
        static let customOriginX = "Sphera.customOriginX"
        static let customOriginY = "Sphera.customOriginY"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var themeKind: ThemeKind {
        get { ThemeKind(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .emerald }
        set { defaults.set(newValue.rawValue, forKey: Keys.theme) }
    }

    public var timeRange: TimeRange {
        get { TimeRange(rawValue: defaults.string(forKey: Keys.timeRange) ?? "") ?? .year }
        set { defaults.set(newValue.rawValue, forKey: Keys.timeRange) }
    }

    public var position: WidgetPosition {
        get { WidgetPosition(rawValue: defaults.string(forKey: Keys.position) ?? "") ?? .bottomCenter }
        set { defaults.set(newValue.rawValue, forKey: Keys.position) }
    }

    public var cardStyle: CardStyle {
        get { CardStyle(rawValue: defaults.string(forKey: Keys.cardStyle) ?? "") ?? .glass }
        set { defaults.set(newValue.rawValue, forKey: Keys.cardStyle) }
    }

    public var customOrigin: CGPoint? {
        get {
            guard defaults.bool(forKey: Keys.hasCustomOrigin) else { return nil }
            return CGPoint(
                x: defaults.double(forKey: Keys.customOriginX),
                y: defaults.double(forKey: Keys.customOriginY)
            )
        }
        set {
            if let point = newValue {
                defaults.set(true, forKey: Keys.hasCustomOrigin)
                defaults.set(Double(point.x), forKey: Keys.customOriginX)
                defaults.set(Double(point.y), forKey: Keys.customOriginY)
            } else {
                defaults.set(false, forKey: Keys.hasCustomOrigin)
            }
        }
    }
}
