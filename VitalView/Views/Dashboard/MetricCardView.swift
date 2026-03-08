import SwiftUI
import Charts

struct MetricCardView: View {
    let data: MetricCardData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: data.type.iconName)
                    .font(.title2)
                    .foregroundStyle(color)
                Text(data.type.displayName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(data.formattedValue)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                Text(data.type.unitLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if !data.trendValues.isEmpty {
                Chart {
                    ForEach(Array(data.trendValues.enumerated()), id: \.offset) { index, value in
                        LineMark(
                            x: .value("Day", index),
                            y: .value("Value", value)
                        )
                        .foregroundStyle(color.gradient)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2))

                        AreaMark(
                            x: .value("Day", index),
                            y: .value("Value", value)
                        )
                        .foregroundStyle(color.opacity(0.2).gradient)
                        .interpolationMethod(.catmullRom)
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 50)
            }
        }
        .padding(16)
        .background(.thickMaterial, in: .rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .fill(color.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(color.opacity(0.5), lineWidth: 1.5)
        )
        .shadow(color: color.opacity(0.25), radius: 10, y: 4)
        .hoverEffect(.lift)
    }

    private var color: Color {
        Color(data.type.accentColor)
    }
}

private extension Color {
    init(_ name: String) {
        switch name {
        case "red": self = .red
        case "blue": self = .blue
        case "green": self = .green
        case "orange": self = .orange
        case "purple": self = .purple
        case "teal": self = .teal
        case "cyan": self = .cyan
        case "mint": self = .mint
        case "yellow": self = .yellow
        case "brown": self = .brown
        default: self = .primary
        }
    }
}
