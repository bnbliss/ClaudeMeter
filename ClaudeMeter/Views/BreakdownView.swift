import SwiftUI

/// A ranked horizontal-bar list of grouped usage (by project, model, or branch).
struct BreakdownView: View {

    let items: [GroupedUsage]
    var limit: Int = 8

    var body: some View {
        if items.isEmpty {
            Text("No data in this range")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
        } else {
            let maxCost = max(items.map(\.cost).max() ?? 0, 0.000001)
            VStack(spacing: 10) {
                ForEach(items.prefix(limit)) { item in
                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            Text(item.key)
                                .font(.subheadline)
                                .lineLimit(1)
                                .truncationMode(.middle)

                            Spacer(minLength: 8)

                            Text(MetricFormatter.currency(item.cost))
                                .font(.system(.subheadline, design: .monospaced))

                            Text(MetricFormatter.tokens(item.tokens))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .frame(width: 56, alignment: .trailing)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.secondary.opacity(0.15))
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.65))
                                    .frame(width: max(4, geo.size.width * CGFloat(item.cost / maxCost)))
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
        }
    }
}
