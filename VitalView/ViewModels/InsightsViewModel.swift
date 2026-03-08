import SwiftUI
import HealthKit

@Observable
final class InsightsViewModel {
    var insights: [HealthInsight] = []
    var correlations: [CorrelationResult] = []
    var isLoading = false

    private let gateway = HealthDataGateway()
    private let insightGenerator = InsightGenerator()
    private let correlationEngine = CorrelationEngine()

    private let trackedMetrics: [HealthMetricType] = [
        .heartRate, .stepCount, .bloodGlucose,
        .activeEnergy, .oxygenSaturation, .restingHeartRate
    ]

    func loadInsights() async {
        isLoading = true
        defer { isLoading = false }

        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .day, value: -30, to: endDate)!

        var metricData: [HealthMetricType: (series: SIMDHealthTimeSeries, dates: [Date])] = [:]

        // Fetch data for all tracked metrics
        await withTaskGroup(of: (HealthMetricType, SIMDHealthTimeSeries, [Date])?.self) { group in
            for metric in trackedMetrics {
                group.addTask { [gateway] in
                    do {
                        let series = try await gateway.queryTimeSeries(
                            type: metric.quantityType,
                            unit: metric.unit,
                            from: startDate,
                            to: endDate
                        )
                        let dates = series.timestamps.map { Date(timeIntervalSinceReferenceDate: $0) }
                        return (metric, series, dates)
                    } catch {
                        return nil
                    }
                }
            }

            for await result in group {
                if let (metric, series, dates) = result {
                    metricData[metric] = (series, dates)
                }
            }
        }

        // If no real data, use mock
        if metricData.isEmpty {
            metricData = generateMockMetricData()
        }

        // Generate insights
        insights = await insightGenerator.generateInsights(metricData: metricData)

        // Generate correlations
        let metricValues = metricData.mapValues { $0.series.values }
        correlations = await correlationEngine.analyzeCorrelations(metrics: metricValues)
    }

    private func generateMockMetricData() -> [HealthMetricType: (series: SIMDHealthTimeSeries, dates: [Date])] {
        var data: [HealthMetricType: (series: SIMDHealthTimeSeries, dates: [Date])] = [:]
        let count = 30

        for metric in trackedMetrics {
            let range = mockRange(for: metric)
            let values = (0..<count).map { _ in Float.random(in: range) }
            let timestamps = (0..<count).map { Double($0) * 86400 }
            let dates = timestamps.map { Date(timeIntervalSinceNow: $0 - Double(count) * 86400) }
            let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)
            data[metric] = (series, dates)
        }

        return data
    }

    private func mockRange(for metric: HealthMetricType) -> ClosedRange<Float> {
        switch metric {
        case .heartRate: 60...100
        case .stepCount: 3000...12000
        case .bloodGlucose: 70...140
        case .activeEnergy: 200...600
        case .oxygenSaturation: 0.94...0.99
        case .restingHeartRate: 55...75
        default: 50...100
        }
    }
}
