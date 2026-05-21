import SwiftUI
import Charts

/// A bar chart of estimated daily spend over the active range.
struct SpendChartView: View {

    let daily: [DailyUsage]

    var body: some View {
        Chart(daily) { day in
            BarMark(
                x: .value("Day", day.date, unit: .day),
                y: .value("Cost", day.cost)
            )
            .foregroundStyle(Color.accentColor.gradient)
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.narrow).day())
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(MetricFormatter.currencyWhole(amount))
                    }
                }
            }
        }
        .frame(height: 200)
    }
}
