import CoreGraphics
import Foundation

public struct MonthLabel: Identifiable, Equatable, Sendable {
    public let id: Int
    public let name: String
    public let weekIndex: Int

    public init(id: Int, name: String, weekIndex: Int) {
        self.id = id
        self.name = name
        self.weekIndex = weekIndex
    }
}

public enum CalendarFormatter {
    private static let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static let numberFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f
    }()

    /// Computes non-overlapping month labels aligned with week column offsets.
    public static func monthLabels(for weeks: [ContributionWeek], step: CGFloat, minimumGap: CGFloat = 30) -> [MonthLabel] {
        var labels: [MonthLabel] = []
        var lastMonth = -1
        var lastX: CGFloat = -100

        for (index, week) in weeks.enumerated() {
            let sampleDate = week.days.first(where: { $0.date.hasSuffix("-01") })?.date ?? week.firstDay
            let parts = sampleDate.split(separator: "-")
            guard parts.count == 3, let month = Int(parts[1]), (1...12).contains(month) else { continue }

            let x = CGFloat(index) * step
            if month != lastMonth && (x - lastX) >= minimumGap {
                labels.append(MonthLabel(id: index, name: monthNames[month - 1], weekIndex: index))
                lastMonth = month
                lastX = x
            }
        }
        return labels
    }

    public static func formattedTime(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    public static func formattedNumber(_ value: Int) -> String {
        numberFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
