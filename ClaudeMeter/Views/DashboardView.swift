import SwiftUI

/// The Usage Analytics window: cost/token trends, per-dimension breakdowns, and
/// a spend forecast, all built from local Claude Code logs.
struct DashboardView: View {

    @StateObject private var vm = DashboardViewModel()
    @ObservedObject private var settings = AppSettings.shared
    @State private var dimension: BreakdownDimension = .project

    enum BreakdownDimension: String, CaseIterable, Identifiable {
        case project = "Project"
        case model = "Model"
        case branch = "Branch"
        var id: String { rawValue }
    }

    var body: some View {
        content
            .frame(minWidth: 580, minHeight: 640)
            .task {
                if !vm.hasLoaded {
                    await vm.reload()
                }
            }
    }

    // MARK: - Main content

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                if vm.isSample {
                    sampleBanner
                }

                if vm.summary.entries.isEmpty && vm.hasLoaded {
                    emptyState
                } else {
                    statCards
                    if settings.monthlyBudget > 0 {
                        BudgetCard(monthValue: vm.rolling.monthValue, monthlyBudget: settings.monthlyBudget)
                    }
                    spendSection
                    breakdownSection
                    ForecastCard(forecast: vm.summary.forecast)
                }

                footer
            }
            .padding(20)
        }
        .overlay {
            if vm.isLoading && !vm.hasLoaded {
                ProgressView("Reading usage history…")
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Usage Analytics")
                    .font(.title2).bold()
                Text("API-equivalent value of your local Claude Code usage")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Picker("", selection: $vm.range) {
                ForEach(UsageRange.allCases) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()

            Button {
                Task { await vm.reload() }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .disabled(vm.isLoading)
            .help("Refresh")
        }
    }

    private var statCards: some View {
        HStack(spacing: 12) {
            StatCard(title: "API Value", value: MetricFormatter.currency(vm.summary.totalCost), systemImage: "dollarsign.circle")
            StatCard(title: "Tokens", value: MetricFormatter.tokens(vm.summary.totalTokens), systemImage: "number")
            StatCard(title: "Messages", value: "\(vm.summary.messageCount)", systemImage: "bubble.left.and.bubble.right")
            StatCard(title: "Sessions", value: "\(vm.summary.sessionCount)", systemImage: "rectangle.stack")
        }
    }

    private var spendSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Daily Spend")
                .font(.headline)
            SpendChartView(daily: vm.summary.daily)
        }
    }

    private var breakdownSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Breakdown")
                    .font(.headline)
                Spacer()
                Picker("", selection: $dimension) {
                    ForEach(BreakdownDimension.allCases) { dim in
                        Text(dim.rawValue).tag(dim)
                    }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            BreakdownView(items: breakdownItems)
        }
    }

    private var breakdownItems: [GroupedUsage] {
        switch dimension {
        case .project: return vm.summary.byProject
        case .model: return vm.summary.byModel
        case .branch: return vm.summary.byBranch
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let error = vm.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            Text("Values are what this usage would cost at Anthropic's API list prices — your Pro/Max subscription covers it. Estimates only. Not affiliated with Anthropic.")
                .font(.caption2)
                .foregroundColor(.secondary)
            Button("Change Folder…") { vm.changeFolder() }
                .buttonStyle(.link)
                .font(.caption2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Empty / gate states

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray")
                .font(.title)
                .foregroundColor(.secondary)
            Text("No usage found in this range")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var sampleBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "wand.and.stars")
                .foregroundColor(.accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text("Showing sample data")
                    .font(.subheadline).fontWeight(.semibold)
                Text("Grant access to your \u{201C}.claude\u{201D} folder to see your own usage.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button("Use My Usage") {
                vm.grantAccess()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.1)))
    }
}

// MARK: - Cards

private struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3).bold()
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.08)))
    }
}

private struct BudgetCard: View {
    let monthValue: Double
    let monthlyBudget: Double

    private var fraction: Double { min(max(monthValue / monthlyBudget, 0), 1) }
    private var pct: Int { Int((monthValue / monthlyBudget * 100).rounded()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Monthly Budget", systemImage: "target")
                    .font(.headline)
                Spacer()
                Text("\(MetricFormatter.currency(monthValue)) / \(MetricFormatter.currency(monthlyBudget))")
                    .font(.system(.subheadline, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5).fill(Color.secondary.opacity(0.2))
                    RoundedRectangle(cornerRadius: 5)
                        .fill(ColorHelper.colorForUsage(Double(pct)))
                        .frame(width: max(0, geo.size.width * CGFloat(fraction)))
                }
            }
            .frame(height: 10)
            Text(monthValue > monthlyBudget
                 ? "\(pct)% — over budget this month"
                 : "\(pct)% of this month's budget used")
                .font(.caption)
                .foregroundColor(monthValue > monthlyBudget ? .red : .secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.08)))
    }
}

private struct ForecastCard: View {
    let forecast: UsageForecast

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Forecast", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)

            HStack(spacing: 12) {
                metric("Today", MetricFormatter.currency(forecast.todayCost))
                metric("Daily avg", MetricFormatter.currency(forecast.dailyAverageCost))
                metric("Projected / mo", MetricFormatter.currency(forecast.projectedMonthlyCost))
            }

            Text(summaryLine)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.accentColor.opacity(0.08)))
    }

    private var summaryLine: String {
        guard forecast.projectedMonthlyCost > 0 else {
            return "Not enough activity yet to project spend."
        }
        return "At your current pace, expect about \(MetricFormatter.currency(forecast.projectedMonthlyCost)) over the next 30 days (\(forecast.activeDayCount) active day\(forecast.activeDayCount == 1 ? "" : "s") so far)."
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3).bold()
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
