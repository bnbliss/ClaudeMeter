import SwiftUI

/// A row displaying usage percentage with progress bar and reset time
struct UsageRowView: View {

    let title: String
    let percentage: Double
    let resetAt: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header row
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Text("\(Int(percentage))%")
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(ColorHelper.colorForUsage(percentage))
            }

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.2))

                    // Filled portion
                    RoundedRectangle(cornerRadius: 4)
                        .fill(ColorHelper.colorForUsage(percentage))
                        .frame(width: max(0, geometry.size.width * CGFloat(percentage / 100)))
                        .animation(.easeInOut(duration: 0.3), value: percentage)
                }
            }
            .frame(height: 8)

            // Reset time
            Text(TimeFormatter.resetDescription(for: resetAt))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        UsageRowView(
            title: "Session (5h)",
            percentage: 35,
            resetAt: Date().addingTimeInterval(3600 * 2)
        )

        UsageRowView(
            title: "Weekly (7d)",
            percentage: 72,
            resetAt: Date().addingTimeInterval(3600 * 48)
        )

        UsageRowView(
            title: "Critical",
            percentage: 95,
            resetAt: Date().addingTimeInterval(3600)
        )
    }
    .padding()
    .frame(width: 250)
}
