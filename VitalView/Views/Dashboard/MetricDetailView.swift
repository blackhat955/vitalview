import SwiftUI
import Charts

struct MetricDetailView: View {
    let metricType: HealthMetricType
    @State private var timeRange: TimeRange = .week
    @State private var dataPoints: [StatisticsPoint] = []
    @State private var isLoading = false
    @State private var selectedPoint: StatisticsPoint?

    private let gateway = HealthDataGateway()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                headerSection
                timeRangePicker
                chartSection
                statisticsSection
                if !dataPoints.isEmpty {
                    dataTableSection
                }
            }
            .padding()
        }
        .navigationTitle(metricType.displayName)
        .task(id: timeRange) {
            await loadData()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 16) {
            Image(systemName: metricType.iconName)
                .font(.system(size: 40))
                .foregroundStyle(metricColor)
                .frame(width: 64, height: 64)
                .background(metricColor.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(metricType.displayName)
                    .font(.title2.bold())
                if let latest = dataPoints.last {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(formatValue(latest.average))
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .contentTransition(.numericText())
                        Text(metricType.unitLabel)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            if isLoading {
                ProgressView()
            }
        }
    }

    // MARK: - Time Range Picker

    private var timeRangePicker: some View {
        Picker("Time Range", selection: $timeRange) {
            ForEach(TimeRange.allCases) { range in
                Text(range.label).tag(range)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trend")
                .font(.headline)
                .foregroundStyle(.secondary)

            Chart {
                ForEach(Array(dataPoints.enumerated()), id: \.offset) { index, point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Avg", point.average)
                    )
                    .foregroundStyle(metricColor.gradient)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))

                    AreaMark(
                        x: .value("Date", point.date),
                        yStart: .value("Min", point.min),
                        yEnd: .value("Max", point.max)
                    )
                    .foregroundStyle(metricColor.opacity(0.1).gradient)
                    .interpolationMethod(.catmullRom)

                    if let selected = selectedPoint, selected.date == point.date {
                        PointMark(
                            x: .value("Date", point.date),
                            y: .value("Avg", point.average)
                        )
                        .foregroundStyle(metricColor)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            VStack(spacing: 2) {
                                Text(formatValue(selected.average))
                                    .font(.caption.bold())
                                Text(selected.date.formatted(.dateTime.month(.abbreviated).day()))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(8)
                            .background(.regularMaterial, in: .rect(cornerRadius: 8))
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: timeRange.strideComponent, count: timeRange.strideCount)) {
                    AxisValueLabel(format: timeRange.dateFormat)
                    AxisGridLine()
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let v = value.as(Float.self) {
                            Text(formatValue(v))
                        }
                    }
                    AxisGridLine()
                }
            }
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    selectPoint(at: value.location, proxy: proxy, geo: geo)
                                }
                                .onEnded { _ in
                                    selectedPoint = nil
                                }
                        )
                }
            }
            .frame(height: 260)
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: 16))
        }
    }

    // MARK: - Statistics Cards

    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Statistics")
                .font(.headline)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                StatCard(title: "Average", value: formatValue(average), icon: "equal.circle.fill", color: metricColor)
                StatCard(title: "Minimum", value: formatValue(minimum), icon: "arrow.down.circle.fill", color: .blue)
                StatCard(title: "Maximum", value: formatValue(maximum), icon: "arrow.up.circle.fill", color: .orange)
                StatCard(title: "Range", value: formatValue(maximum - minimum), icon: "arrow.up.arrow.down.circle.fill", color: .purple)
            }
        }
    }

    // MARK: - Data Table

    private var dataTableSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Daily Breakdown")
                .font(.headline)
                .foregroundStyle(.secondary)

            VStack(spacing: 1) {
                ForEach(Array(dataPoints.suffix(10).reversed().enumerated()), id: \.offset) { _, point in
                    HStack {
                        Text(point.date.formatted(.dateTime.month(.abbreviated).day().weekday(.abbreviated)))
                            .font(.subheadline)
                        Spacer()
                        Text("\(formatValue(point.min)) – \(formatValue(point.max))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatValue(point.average))
                            .font(.subheadline.bold())
                            .frame(width: 60, alignment: .trailing)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: .rect(cornerRadius: 8))
                }
            }
        }
    }

    // MARK: - Helpers

    private var average: Float {
        guard !dataPoints.isEmpty else { return 0 }
        return dataPoints.map(\.average).reduce(0, +) / Float(dataPoints.count)
    }

    private var minimum: Float {
        dataPoints.map(\.min).min() ?? 0
    }

    private var maximum: Float {
        dataPoints.map(\.max).max() ?? 0
    }

    private var metricColor: Color {
        Color(metricType.accentColor)
    }

    private func formatValue(_ value: Float) -> String {
        if metricType == .stepCount || value >= 1000 {
            return String(format: "%.0f", value)
        }
        if metricType == .oxygenSaturation {
            return String(format: "%.1f%%", value * 100)
        }
        return String(format: value >= 100 ? "%.0f" : "%.1f", value)
    }

    private func selectPoint(at location: CGPoint, proxy: ChartProxy, geo: GeometryProxy) {
        let xPos = location.x - geo[proxy.plotFrame!].origin.x
        guard let date: Date = proxy.value(atX: xPos) else { return }
        selectedPoint = dataPoints.min(by: {
            abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date))
        })
    }

    private func loadData() async {
        isLoading = true
        defer { isLoading = false }

        let endDate = Date()
        let startDate = timeRange.startDate(from: endDate)
        let interval = timeRange.interval

        do {
            if metricType.isCumulative {
                dataPoints = try await gateway.queryCumulativeStatistics(
                    type: metricType.quantityType,
                    unit: metricType.unit,
                    from: startDate,
                    to: endDate,
                    interval: interval
                )
            } else {
                dataPoints = try await gateway.queryStatistics(
                    type: metricType.quantityType,
                    unit: metricType.unit,
                    from: startDate,
                    to: endDate,
                    interval: interval
                )
            }
        } catch {
            // Fall back to mock data
            dataPoints = generateMockData(from: startDate, to: endDate, interval: interval)
        }
    }

    private func generateMockData(from start: Date, to end: Date, interval: DateComponents) -> [StatisticsPoint] {
        var points: [StatisticsPoint] = []
        var current = start
        let cal = Calendar.current
        while current < end {
            let base = Float.random(in: mockRange)
            let variance = base * 0.1
            points.append(StatisticsPoint(
                date: current,
                average: base,
                min: base - variance,
                max: base + variance
            ))
            current = cal.date(byAdding: interval, to: current) ?? end
        }
        return points
    }

    private var mockRange: ClosedRange<Float> {
        switch metricType {
        case .heartRate: 62...95
        case .stepCount: 3000...12000
        case .bloodGlucose: 80...130
        case .oxygenSaturation: 0.94...0.99
        case .activeEnergy: 200...550
        case .bodyTemperature: 36.2...37.1
        case .restingHeartRate: 55...72
        case .heartRateVariability: 25...70
        case .bloodPressureSystolic: 112...138
        case .bloodPressureDiastolic: 72...88
        case .bodyMass: 68...75
        case .respiratoryRate: 13...18
        case .dietaryCarbohydrates: 120...280
        case .exerciseMinutes: 15...60
        case .distanceWalkingRunning: 2000...10000
        case .flightsClimbed: 2...15
        case .standHours: 6...14
        case .bodyMassIndex: 20...30
        case .bodyFatPercentage: 15...35
        case .leanBodyMass: 45...65
        case .sleepDuration: 5...9
        case .sleepHeartRate: 50...65
        case .walkingHeartRateAverage: 90...120
        case .peakExpiratoryFlowRate: 300...600
        case .forcedVitalCapacity: 3.0...5.5
        case .environmentalAudioExposure: 50...85
        case .headphoneAudioExposure: 55...90
        case .walkingSpeed: 0.8...1.5
        case .walkingStepLength: 0.5...0.9
        case .walkingDoubleSupportPercentage: 20...35
        case .walkingAsymmetryPercentage: 3...15
        case .sixMinuteWalkTestDistance: 300...600
        case .stairAscentSpeed: 0.5...1.5
        case .stairDescentSpeed: 0.5...1.5
        case .waterIntake: 1.0...3.5
        case .mindfulMinutes: 0...30
        default: 0...100
        }
    }
}

// MARK: - Stat Card

private struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title3.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
    }
}

// MARK: - Color from string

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

// MARK: - Time Range

enum TimeRange: String, CaseIterable, Identifiable {
    case week = "1W"
    case twoWeeks = "2W"
    case month = "1M"
    case threeMonths = "3M"
    case sixMonths = "6M"
    case year = "1Y"

    var id: String { rawValue }
    var label: String { rawValue }

    func startDate(from end: Date) -> Date {
        let cal = Calendar.current
        switch self {
        case .week: return cal.date(byAdding: .day, value: -7, to: end)!
        case .twoWeeks: return cal.date(byAdding: .day, value: -14, to: end)!
        case .month: return cal.date(byAdding: .month, value: -1, to: end)!
        case .threeMonths: return cal.date(byAdding: .month, value: -3, to: end)!
        case .sixMonths: return cal.date(byAdding: .month, value: -6, to: end)!
        case .year: return cal.date(byAdding: .year, value: -1, to: end)!
        }
    }

    var interval: DateComponents {
        switch self {
        case .week, .twoWeeks: return DateComponents(day: 1)
        case .month: return DateComponents(day: 1)
        case .threeMonths, .sixMonths: return DateComponents(weekOfYear: 1)
        case .year: return DateComponents(month: 1)
        }
    }

    var strideComponent: Calendar.Component {
        switch self {
        case .week, .twoWeeks: return .day
        case .month: return .day
        case .threeMonths, .sixMonths: return .weekOfYear
        case .year: return .month
        }
    }

    var strideCount: Int {
        switch self {
        case .week: return 1
        case .twoWeeks: return 2
        case .month: return 5
        case .threeMonths: return 2
        case .sixMonths: return 4
        case .year: return 2
        }
    }

    var dateFormat: Date.FormatStyle {
        switch self {
        case .week, .twoWeeks: return .dateTime.weekday(.abbreviated)
        case .month: return .dateTime.day()
        case .threeMonths, .sixMonths: return .dateTime.month(.abbreviated).day()
        case .year: return .dateTime.month(.abbreviated)
        }
    }
}
