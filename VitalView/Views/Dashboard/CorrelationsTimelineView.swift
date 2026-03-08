import SwiftUI
import Charts

// MARK: - Correlations Timeline View

struct CorrelationsTimelineView: View {
    let metrics: [MetricCardData]
    @State private var selectedMetricA: HealthMetricType = .heartRate
    @State private var selectedMetricB: HealthMetricType = .stepCount
    @State private var correlationResult: Float = 0
    @State private var isAnalyzing = false

    private let correlationEngine = CorrelationEngine()

    private var availableMetrics: [HealthMetricType] {
        metrics.map(\.type)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                metricSelectors
                if !metricsA.isEmpty && !metricsB.isEmpty {
                    overlaidChart
                    correlationCard
                    dailyComparisonList
                }
            }
            .padding()
        }
        .navigationTitle("Correlations")
        .onChange(of: selectedMetricA) { computeCorrelation() }
        .onChange(of: selectedMetricB) { computeCorrelation() }
        .onAppear { computeCorrelation() }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Health Correlations")
                    .font(.title2.bold())
                Text("See how your metrics relate to each other")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.triangle.branch")
                .font(.largeTitle)
                .foregroundStyle(.purple.gradient)
        }
    }

    // MARK: - Metric Selectors

    private var metricSelectors: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Metric A")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Picker("Metric A", selection: $selectedMetricA) {
                    ForEach(availableMetrics, id: \.self) { metric in
                        Label(metric.displayName, systemImage: metric.iconName)
                            .tag(metric)
                    }
                }
                .pickerStyle(.menu)
                .padding(10)
                .background(.regularMaterial, in: .rect(cornerRadius: 10))
            }

            Image(systemName: "arrow.left.arrow.right")
                .foregroundStyle(.secondary)
                .padding(.top, 20)

            VStack(alignment: .leading, spacing: 6) {
                Text("Metric B")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Picker("Metric B", selection: $selectedMetricB) {
                    ForEach(availableMetrics, id: \.self) { metric in
                        Label(metric.displayName, systemImage: metric.iconName)
                            .tag(metric)
                    }
                }
                .pickerStyle(.menu)
                .padding(10)
                .background(.regularMaterial, in: .rect(cornerRadius: 10))
            }
        }
    }

    // MARK: - Overlaid Chart

    private var overlaidChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle().fill(colorA).frame(width: 10, height: 10)
                Text(selectedMetricA.displayName).font(.caption)
                Spacer().frame(width: 20)
                Circle().fill(colorB).frame(width: 10, height: 10)
                Text(selectedMetricB.displayName).font(.caption)
            }
            .padding(.horizontal)

            Chart {
                ForEach(Array(normalizedA.enumerated()), id: \.offset) { index, value in
                    LineMark(
                        x: .value("Day", index),
                        y: .value("A", value)
                    )
                    .foregroundStyle(colorA.gradient)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                }
                ForEach(Array(normalizedB.enumerated()), id: \.offset) { index, value in
                    LineMark(
                        x: .value("Day", index),
                        y: .value("B", value)
                    )
                    .foregroundStyle(colorB.gradient)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, dash: [6, 3]))
                }
            }
            .chartYScale(domain: 0...1)
            .chartYAxis {
                AxisMarks(values: [0, 0.5, 1.0]) { value in
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(v == 0 ? "Low" : v == 1 ? "High" : "Mid")
                                .font(.caption2)
                        }
                    }
                    AxisGridLine()
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    if let idx = value.as(Int.self) {
                        AxisValueLabel {
                            Text("D\(idx + 1)").font(.caption2)
                        }
                    }
                }
            }
            .frame(height: 220)
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: 16))
        }
    }

    // MARK: - Correlation Card

    private var correlationCard: some View {
        HStack(spacing: 16) {
            VStack(spacing: 8) {
                Text(String(format: "%.2f", correlationResult))
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(correlationColor)
                Text("Correlation")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 120)

            VStack(alignment: .leading, spacing: 6) {
                Text(correlationLabel)
                    .font(.headline)
                    .foregroundStyle(correlationColor)
                Text(correlationDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(correlationColor.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Daily Comparison

    private var dailyComparisonList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Daily Values")
                .font(.headline)
                .foregroundStyle(.secondary)

            let count = min(metricsA.count, metricsB.count)
            ForEach(0..<min(count, 7), id: \.self) { i in
                HStack {
                    Text("Day \(i + 1)")
                        .font(.subheadline)
                        .frame(width: 50, alignment: .leading)
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text(String(format: "%.1f", metricsA[i]))
                            .font(.caption.bold())
                            .foregroundStyle(colorA)
                        Text(selectedMetricA.unitLabel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 80, alignment: .trailing)
                    VStack(alignment: .trailing) {
                        Text(String(format: "%.1f", metricsB[i]))
                            .font(.caption.bold())
                            .foregroundStyle(colorB)
                        Text(selectedMetricB.unitLabel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 80, alignment: .trailing)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: .rect(cornerRadius: 8))
            }
        }
    }

    // MARK: - Helpers

    private var metricsA: [Double] {
        metrics.first(where: { $0.type == selectedMetricA })?.trendValues ?? []
    }

    private var metricsB: [Double] {
        metrics.first(where: { $0.type == selectedMetricB })?.trendValues ?? []
    }

    private var normalizedA: [Double] {
        normalize(metricsA)
    }

    private var normalizedB: [Double] {
        normalize(metricsB)
    }

    private func normalize(_ values: [Double]) -> [Double] {
        guard let min = values.min(), let max = values.max(), max > min else {
            return values.map { _ in 0.5 }
        }
        return values.map { ($0 - min) / (max - min) }
    }

    private var colorA: Color {
        Color.blue
    }

    private var colorB: Color {
        Color.orange
    }

    private func computeCorrelation() {
        let a = metricsA.map { Float($0) }
        let b = metricsB.map { Float($0) }
        correlationResult = correlationEngine.pearsonCorrelation(a, b)
    }

    private var correlationLabel: String {
        let abs = abs(correlationResult)
        if abs >= 0.7 { return "Strong \(correlationResult > 0 ? "Positive" : "Negative")" }
        if abs >= 0.4 { return "Moderate \(correlationResult > 0 ? "Positive" : "Negative")" }
        if abs >= 0.2 { return "Weak \(correlationResult > 0 ? "Positive" : "Negative")" }
        return "No Significant Correlation"
    }

    private var correlationDescription: String {
        let abs = abs(correlationResult)
        if abs < 0.2 {
            return "These two metrics don't appear to be related based on your recent data."
        }
        let direction = correlationResult > 0
            ? "tend to increase together"
            : "move in opposite directions"
        return "Your \(selectedMetricA.displayName) and \(selectedMetricB.displayName) \(direction). This could suggest a shared underlying factor."
    }

    private var correlationColor: Color {
        let abs = abs(correlationResult)
        if abs >= 0.7 { return correlationResult > 0 ? .green : .red }
        if abs >= 0.4 { return .orange }
        return .gray
    }
}
