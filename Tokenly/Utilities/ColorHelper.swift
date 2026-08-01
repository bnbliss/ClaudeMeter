import SwiftUI

/// Provides color coding based on usage percentage thresholds
struct ColorHelper {

    /// Returns color based on usage percentage
    /// - Green: 0-49% (safe)
    /// - Yellow: 50-74% (caution)
    /// - Orange: 75-89% (warning)
    /// - Red: 90-100% (critical)
    static func colorForUsage(_ percentage: Double) -> Color {
        switch percentage {
        case 0..<50:
            return .green
        case 50..<75:
            return .yellow
        case 75..<90:
            return .orange
        default:
            return .red
        }
    }

    /// Returns SF Symbol name based on usage level
    static func iconForUsage(_ percentage: Double) -> String {
        switch percentage {
        case 0..<25:
            return "circle"
        case 25..<50:
            return "circle.bottomhalf.filled"
        case 50..<75:
            return "circle.lefthalf.filled"
        case 75..<90:
            return "circle.righthalf.filled"
        default:
            return "circle.fill"
        }
    }

    /// Returns a gradient for progress bars
    static func gradientForUsage(_ percentage: Double) -> LinearGradient {
        let color = colorForUsage(percentage)
        return LinearGradient(
            colors: [color.opacity(0.7), color],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    /// Returns status description
    static func statusText(_ percentage: Double) -> String {
        switch percentage {
        case 0..<50:
            return "Good"
        case 50..<75:
            return "Moderate"
        case 75..<90:
            return "High"
        default:
            return "Critical"
        }
    }
}
