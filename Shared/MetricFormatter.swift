import Foundation

/// Formats currency and token counts for compact display.
/// Shared between the app and the widget extension.
struct MetricFormatter {

    /// Formats a USD amount, collapsing tiny non-zero values to "<$0.01".
    static func currency(_ value: Double) -> String {
        if value > 0 && value < 0.01 { return "<$0.01" }
        return value.formatted(.currency(code: "USD").precision(.fractionLength(2)))
    }

    /// Formats a USD amount with no fractional digits (for axes / large numbers).
    static func currencyWhole(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    /// Formats a token count compactly (e.g. "1.2M", "34.5K", "980").
    static func tokens(_ count: Int) -> String {
        let value = Double(count)
        if value >= 1_000_000 {
            return String(format: "%.1fM", value / 1_000_000)
        }
        if value >= 1_000 {
            return String(format: "%.1fK", value / 1_000)
        }
        return "\(count)"
    }
}
