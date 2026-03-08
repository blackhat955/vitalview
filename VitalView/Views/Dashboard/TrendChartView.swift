import SwiftUI
import Charts

struct TrendChartView: View {
    let title: String
    let dataPoints: [StatisticsPoint]
    let color: Color
    let unitLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                if let latest = dataPoints.last {
                    Text("\(String(format: "%.1f", latest.average)) \(unitLabel)")
                        .font(.subheadline.bold())
                        .foregroundStyle(color)
                }
            }

            if dataPoints.isEmpty {
                ContentUnavailableView("No Data", systemImage: "chart.line.downtrend.xyaxis")
                    .frame(height: 200)
            } else {
                Chart {
                    ForEach(Array(dataPoints.enumerated()), id: \.offset) { _, point in
                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Value", point.average)
                        )
                        .foregroundStyle(color.gradient)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2))

                        AreaMark(
                            x: .value("Date", point.date),
                            yStart: .value("Min", point.min),
                            yEnd: .value("Max", point.max)
                        )
                        .foregroundStyle(color.opacity(0.08).gradient)
                        .interpolationMethod(.catmullRom)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) {
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        AxisGridLine()
                    }
                }
                .frame(height: 200)
            }
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 16))
    }
}
