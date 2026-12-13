import SwiftUI

/// Concrete palette implementation of `ColorThemeProviding` (Open/Closed Principle).
public struct PaletteTheme: ColorThemeProviding {
    public let accentColor: Color
    private let levels: [Color]

    public init(accent: Color, levels: [Color]) {
        self.accentColor = accent
        self.levels = levels
    }

    public func color(for level: Int) -> Color {
        guard level >= 0 && level < levels.count else {
            return levels.first ?? Color.white.opacity(0.08)
        }
        return levels[level]
    }
}

public extension ThemeKind {
    var provider: ColorThemeProviding {
        switch self {
        case .emerald:
            return PaletteTheme(
                accent: Color(red: 0.22, green: 0.85, blue: 0.36),
                levels: [
                    Color.white.opacity(0.08),
                    Color(red: 0.06, green: 0.30, blue: 0.17),
                    Color(red: 0.02, green: 0.46, blue: 0.22),
                    Color(red: 0.14, green: 0.67, blue: 0.27),
                    Color(red: 0.24, green: 0.86, blue: 0.38)
                ]
            )
        case .ocean:
            return PaletteTheme(
                accent: Color(red: 0.22, green: 0.82, blue: 0.98),
                levels: [
                    Color.white.opacity(0.08),
                    Color(red: 0.06, green: 0.22, blue: 0.34),
                    Color(red: 0.06, green: 0.39, blue: 0.56),
                    Color(red: 0.10, green: 0.62, blue: 0.80),
                    Color(red: 0.26, green: 0.85, blue: 0.98)
                ]
            )
        case .sunset:
            return PaletteTheme(
                accent: Color(red: 1.00, green: 0.68, blue: 0.24),
                levels: [
                    Color.white.opacity(0.08),
                    Color(red: 0.34, green: 0.16, blue: 0.06),
                    Color(red: 0.58, green: 0.27, blue: 0.07),
                    Color(red: 0.84, green: 0.46, blue: 0.10),
                    Color(red: 1.00, green: 0.72, blue: 0.24)
                ]
            )
        case .orchid:
            return PaletteTheme(
                accent: Color(red: 0.78, green: 0.48, blue: 1.00),
                levels: [
                    Color.white.opacity(0.08),
                    Color(red: 0.23, green: 0.12, blue: 0.36),
                    Color(red: 0.40, green: 0.20, blue: 0.62),
                    Color(red: 0.60, green: 0.33, blue: 0.86),
                    Color(red: 0.80, green: 0.52, blue: 1.00)
                ]
            )
        case .mono:
            return PaletteTheme(
                accent: Color.white.opacity(0.92),
                levels: [
                    Color.white.opacity(0.07),
                    Color.white.opacity(0.22),
                    Color.white.opacity(0.42),
                    Color.white.opacity(0.68),
                    Color.white.opacity(0.94)
                ]
            )
        }
    }
}
