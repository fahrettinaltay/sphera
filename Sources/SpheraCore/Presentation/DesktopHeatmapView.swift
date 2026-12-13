import SwiftUI

/// Renders a compact, Orbl-inspired GitHub contribution widget inside a tight-fitting window.
/// Uses SwiftUI Canvas to draw all ~371 contribution cells in a single GPU pass for zero desktop lag.
public struct DesktopHeatmapView: View {
    @ObservedObject var viewModel: ContributionViewModel

    public nonisolated static let outerShadowInset: CGFloat = 18
    public nonisolated static let weekdayColumnWidth: CGFloat = 24
    public nonisolated static let weekdayGap: CGFloat = 6

    public init(viewModel: ContributionViewModel) {
        self.viewModel = viewModel
    }

    private var theme: ColorThemeProviding { viewModel.themeKind.provider }
    private var weeks: [ContributionWeek] { viewModel.displayedWeeks }
    private var stats: ContributionStats { viewModel.stats }

    private var cellSize: CGFloat { viewModel.timeRange.cellSize }
    private var cellSpacing: CGFloat { viewModel.timeRange.cellSpacing }
    private var columnStep: CGFloat { cellSize + cellSpacing }

    private var gridWidth: CGFloat {
        Self.computeGridWidth(weekCount: weeks.count, range: viewModel.timeRange)
    }

    private var gridHeight: CGFloat {
        Self.computeGridHeight(range: viewModel.timeRange)
    }

    private var contentWidth: CGFloat {
        Self.computeContentWidth(weekCount: weeks.count, range: viewModel.timeRange)
    }

    public static func computeGridWidth(weekCount: Int, range: TimeRange) -> CGFloat {
        let count = CGFloat(weekCount)
        guard count > 0 else { return 0 }
        return count * range.cellSize + max(0, count - 1) * range.cellSpacing
    }

    public static func computeGridHeight(range: TimeRange) -> CGFloat {
        7 * range.cellSize + 6 * range.cellSpacing
    }

    public static func computeContentWidth(weekCount: Int, range: TimeRange) -> CGFloat {
        let naturalWidth = weekdayColumnWidth + weekdayGap + computeGridWidth(weekCount: weekCount, range: range)
        let minWidth: CGFloat = range == .quarter ? 304 : 340
        return max(naturalWidth, minWidth)
    }

    /// Deterministic fallback window size so NSWindow never collapses to 1x1 before layout.
    public static func estimatedWindowSize(weekCount: Int, range: TimeRange) -> CGSize {
        let contentW = computeContentWidth(weekCount: weekCount, range: range)
        let gridH = computeGridHeight(range: range)
        let width = contentW + 40 + (outerShadowInset * 2)
        let height = 24 + 11 + 17 + gridH + 11 + 16 + 32 + (outerShadowInset * 2)
        return CGSize(width: ceil(width), height: ceil(height))
    }

    public var body: some View {
        Group {
            if !weeks.isEmpty {
                widgetCard
                    .padding(Self.outerShadowInset)
                    .fixedSize()
            } else {
                Color.clear.frame(width: 1, height: 1)
            }
        }
    }

    // MARK: - Main Card

    private var widgetCard: some View {
        ZStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 11) {
                headerBar
                calendarSection
                footerBar
            }
            .frame(width: contentWidth)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(cardBackground)
            .overlay(cardBorder)
            .overlay(moveModeOverlay)
            .shadow(
                color: Color.black.opacity(viewModel.cardStyle == .minimal ? 0.16 : 0.30),
                radius: viewModel.cardStyle == .minimal ? 8 : 14,
                x: 0,
                y: viewModel.cardStyle == .minimal ? 3 : 6
            )

            if viewModel.isMoveMode {
                moveModeBanner
                    .offset(y: -13)
            }
        }
    }

    // MARK: - Move Mode Visuals

    @ViewBuilder
    private var moveModeOverlay: some View {
        if viewModel.isMoveMode {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    theme.accentColor.opacity(0.90),
                    style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])
                )
        }
    }

    private var moveModeBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(theme.accentColor)

            Text("Drag anywhere to place")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.92))

            Button(action: { viewModel.isMoveMode = false }) {
                Text("Done")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundColor(.black.opacity(0.9))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(theme.accentColor))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 4.5)
        .background(
            Capsule(style: .continuous)
                .fill(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.94))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(theme.accentColor.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 8, x: 0, y: 3)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 10) {
            HStack(spacing: 7) {
                Circle()
                    .fill(theme.accentColor)
                    .frame(width: 7, height: 7)

                if !viewModel.username.isEmpty {
                    Text("@\(viewModel.username)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.92))
                }

                Text("·")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.32))

                Text("\(CalendarFormatter.formattedNumber(stats.totalInRange)) contributions")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white.opacity(0.72))
            }
            .lineLimit(1)

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                if stats.currentStreak > 0 {
                    statPill(
                        symbol: "flame.fill",
                        symbolColor: Color(red: 1.0, green: 0.62, blue: 0.22),
                        text: "\(stats.currentStreak)d"
                    )
                }

                if viewModel.timeRange != .quarter && stats.longestStreak > 0 {
                    statPill(
                        symbol: "trophy.fill",
                        symbolColor: Color(red: 1.0, green: 0.82, blue: 0.30),
                        text: "best \(stats.longestStreak)d"
                    )
                }

                if stats.todayCount > 0 {
                    statPill(
                        symbol: "bolt.fill",
                        symbolColor: theme.accentColor,
                        text: "+\(stats.todayCount) today"
                    )
                }
            }
        }
    }

    private func statPill(symbol: String, symbolColor: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(symbolColor)

            Text(text)
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.white.opacity(0.86))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3.5)
        .background(Capsule(style: .continuous).fill(Color.white.opacity(0.07)))
        .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5))
    }

    // MARK: - Calendar Grid (Single-Pass Metal Canvas)

    private var calendarSection: some View {
        let months = CalendarFormatter.monthLabels(for: weeks, step: columnStep)

        return VStack(alignment: .leading, spacing: 5) {
            ZStack(alignment: .topLeading) {
                Color.clear.frame(width: gridWidth, height: 12)
                ForEach(months) { month in
                    Text(month.name)
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.46))
                        .offset(x: CGFloat(month.weekIndex) * columnStep)
                }
            }
            .padding(.leading, Self.weekdayColumnWidth + Self.weekdayGap)

            HStack(alignment: .top, spacing: Self.weekdayGap) {
                VStack(alignment: .trailing, spacing: cellSpacing) {
                    ForEach(0..<7, id: \.self) { row in
                        Text(weekdayLabel(for: row))
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.42))
                            .frame(width: Self.weekdayColumnWidth, height: cellSize, alignment: .trailing)
                    }
                }

                // Single-pass Canvas draws ~371 cells with zero view-tree or shadow-blur overhead
                Canvas { context, _ in
                    let cornerRadius = max(2.0, cellSize * 0.24)
                    for (weekIdx, week) in weeks.enumerated() {
                        let x = CGFloat(weekIdx) * columnStep
                        for day in week.days {
                            let y = CGFloat(day.weekday) * columnStep
                            let rect = CGRect(x: x, y: y, width: cellSize, height: cellSize)
                            let path = Path(roundedRect: rect, cornerRadius: cornerRadius, style: .continuous)

                            if day.level == 4 {
                                let halo = Path(
                                    roundedRect: rect.insetBy(dx: -1.0, dy: -1.0),
                                    cornerRadius: cornerRadius + 1.0,
                                    style: .continuous
                                )
                                context.fill(halo, with: .color(theme.color(for: 4).opacity(0.22)))
                            }

                            context.fill(path, with: .color(theme.color(for: day.level)))
                            context.stroke(
                                path,
                                with: .color(Color.white.opacity(day.level == 0 ? 0.05 : 0.11)),
                                lineWidth: 0.5
                            )
                        }
                    }
                }
                .frame(width: gridWidth, height: gridHeight)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func weekdayLabel(for row: Int) -> String {
        switch row {
        case 1: return "Mon"
        case 3: return "Wed"
        case 5: return "Fri"
        default: return ""
        }
    }

    // MARK: - Footer

    private var footerBar: some View {
        HStack(alignment: .center) {
            HStack(spacing: 5) {
                Text(viewModel.timeRange.shortLabel)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.44))

                if let updated = viewModel.lastUpdated {
                    Text("·")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.28))

                    Text(viewModel.isOffline ? "cached \(CalendarFormatter.formattedTime(updated))" : "synced \(CalendarFormatter.formattedTime(updated))")
                        .font(.system(size: 10, weight: .regular, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(viewModel.isOffline ? Color.orange.opacity(0.75) : .white.opacity(0.40))
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 3) {
                Text("Less")
                    .font(.system(size: 9.5, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.42))

                ForEach(0...4, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(theme.color(for: level))
                        .overlay(
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                        )
                        .frame(width: 8.5, height: 8.5)
                }

                Text("More")
                    .font(.system(size: 9.5, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.42))
            }
        }
    }

    // MARK: - Card Styling

    @ViewBuilder
    private var cardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        switch viewModel.cardStyle {
        case .glass:
            ZStack {
                GlassBackgroundView(material: .hudWindow)
                LinearGradient(
                    colors: [Color.white.opacity(0.07), Color.clear, Color.black.opacity(0.14)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipShape(shape)
        case .matte:
            shape.fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.86),
                        Color(red: 0.05, green: 0.06, blue: 0.08).opacity(0.90)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        case .minimal:
            shape.fill(Color.black.opacity(0.24))
        }
    }

    private var cardBorder: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let topAlpha: Double = viewModel.cardStyle == .minimal ? 0.10 : 0.22
        let bottomAlpha: Double = viewModel.cardStyle == .minimal ? 0.04 : 0.06
        return shape.strokeBorder(
            LinearGradient(
                colors: [Color.white.opacity(topAlpha), Color.white.opacity(bottomAlpha)],
                startPoint: .top,
                endPoint: .bottom
            ),
            lineWidth: 1
        )
    }
}
