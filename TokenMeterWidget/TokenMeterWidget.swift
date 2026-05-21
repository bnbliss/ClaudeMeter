import WidgetKit
import SwiftUI

/// Timeline entry carrying the latest shared usage snapshot.
struct UsageTimelineEntry: TimelineEntry {
    let date: Date
    let snapshot: UsageSnapshot
}

/// Reads the snapshot the app publishes to the App Group container.
struct UsageProvider: TimelineProvider {
    func placeholder(in context: Context) -> UsageTimelineEntry {
        UsageTimelineEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (UsageTimelineEntry) -> Void) {
        completion(UsageTimelineEntry(date: Date(), snapshot: SharedStore.loadSnapshot() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UsageTimelineEntry>) -> Void) {
        let snapshot = SharedStore.loadSnapshot() ?? .placeholder
        let entry = UsageTimelineEntry(date: Date(), snapshot: snapshot)
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct TokenMeterWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: UsageProvider.Entry

    var body: some View {
        switch family {
        case .systemMedium: medium
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label("Today", systemImage: "bolt.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                if entry.snapshot.showsSampleBadge {
                    Text("SAMPLE")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }
            Text(MetricFormatter.currency(entry.snapshot.todayValue))
                .font(.title)
                .bold()
                .minimumScaleFactor(0.6)
            Spacer()
            if let fraction = entry.snapshot.monthFraction {
                budgetBar(fraction: fraction)
                Text("\(Int((fraction * 100).rounded()))% of budget")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("Week \(MetricFormatter.currency(entry.snapshot.weekValue))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TokenMeter — Usage for Claude Code")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                if entry.snapshot.showsSampleBadge {
                    Text("· Sample")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            HStack(spacing: 14) {
                stat("Today", entry.snapshot.todayValue)
                stat("Week", entry.snapshot.weekValue)
                stat("Month", entry.snapshot.monthValue)
            }
            if let fraction = entry.snapshot.monthFraction {
                budgetBar(fraction: fraction)
                Text("\(Int((fraction * 100).rounded()))% of monthly budget (\(MetricFormatter.currency(entry.snapshot.monthlyBudget)))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func stat(_ title: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(MetricFormatter.currency(value))
                .font(.headline)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func budgetBar(fraction: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.secondary.opacity(0.2))
                Capsule()
                    .fill(color(for: fraction))
                    .frame(width: max(4, geo.size.width * CGFloat(min(fraction, 1))))
            }
        }
        .frame(height: 6)
    }

    private func color(for fraction: Double) -> Color {
        switch fraction {
        case ..<0.5: return .green
        case ..<0.75: return .yellow
        case ..<0.9: return .orange
        default: return .red
        }
    }
}

struct TokenMeterWidget: Widget {
    let kind = "TokenMeterWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: UsageProvider()) { entry in
            TokenMeterWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Usage")
        .description("Your Claude Code usage value, today and this month.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct TokenMeterWidgetBundle: WidgetBundle {
    var body: some Widget {
        TokenMeterWidget()
    }
}
