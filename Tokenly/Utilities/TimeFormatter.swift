import Foundation

/// Utility for formatting dates and time intervals
struct TimeFormatter {

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    private static let countdownFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.zeroFormattingBehavior = .dropAll
        return formatter
    }()

    private static let shortTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    /// Returns relative time string (e.g., "2 min ago", "in 3 hr")
    static func relativeTime(from date: Date) -> String {
        return relativeFormatter.localizedString(for: date, relativeTo: Date())
    }

    /// Returns countdown string (e.g., "2h 30m")
    static func countdown(to date: Date) -> String {
        let interval = date.timeIntervalSince(Date())
        guard interval > 0 else { return "now" }
        return countdownFormatter.string(from: interval) ?? "soon"
    }

    /// Returns formatted time (e.g., "3:45 PM")
    static func shortTime(from date: Date) -> String {
        return shortTimeFormatter.string(from: date)
    }

    /// Returns a friendly reset time description
    static func resetDescription(for date: Date) -> String {
        let interval = date.timeIntervalSince(Date())

        if interval <= 0 {
            return "Resetting now"
        } else if interval < 60 {
            return "Resets in <1m"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "Resets in \(minutes)m"
        } else {
            let hours = Int(interval / 3600)
            let minutes = Int((interval.truncatingRemainder(dividingBy: 3600)) / 60)
            if minutes > 0 {
                return "Resets in \(hours)h \(minutes)m"
            } else {
                return "Resets in \(hours)h"
            }
        }
    }
}
