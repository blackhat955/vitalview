import SwiftUI
import HealthKit
import Combine

@Observable
final class DashboardViewModel {

    var metrics: [MetricCardData] = []
    var isLoading = false
    var isAuthorized = false
    var errorMessage: String?

    private let gateway = HealthDataGateway()
    private var isHealthKitAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    // Default metrics to show on the overview dashboard
    private let dashboardMetrics: [HealthMetricType] = [
        // Heart
        .heartRate, .restingHeartRate, .heartRateVariability,
        // Activity
        .stepCount, .activeEnergy, .exerciseMinutes, .distanceWalkingRunning,
        // Metabolic
        .bloodGlucose, .bodyMass, .bodyMassIndex,
        // Respiratory
        .oxygenSaturation, .respiratoryRate,
        // Sleep
        .sleepDuration,
        // Vitals
        .bodyTemperature,
        // Hearing
        .environmentalAudioExposure, .headphoneAudioExposure,
        // Mobility
        .walkingSpeed, .walkingAsymmetryPercentage,
        // Other
        .waterIntake,
    ]

    func requestAuthorization() async {
        guard isHealthKitAvailable else {
            errorMessage = "HealthKit is not available on this device."
            loadMockData()
            return
        }
        do {
            try await gateway.requestAuthorization()
            isAuthorized = true
            await loadAllMetrics()
        } catch {
            errorMessage = error.localizedDescription
            loadMockData()
        }
    }

    func loadAllMetrics() async {
        isLoading = true
        defer { isLoading = false }

        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .day, value: -7, to: endDate)!

        await withTaskGroup(of: MetricCardData?.self) { group in
            for metric in dashboardMetrics {
                group.addTask { [gateway] in
                    await Self.fetchMetric(metric, from: startDate, to: endDate, gateway: gateway)
                }
            }

            var results: [MetricCardData] = []
            for await result in group {
                if let data = result {
                    results.append(data)
                }
            }
            // Sort to match dashboardMetrics order
            metrics = results.sorted { a, b in
                let aIdx = dashboardMetrics.firstIndex(of: a.type) ?? 0
                let bIdx = dashboardMetrics.firstIndex(of: b.type) ?? 0
                return aIdx < bIdx
            }
        }
    }

    private static func fetchMetric(
        _ metric: HealthMetricType,
        from startDate: Date,
        to endDate: Date,
        gateway: HealthDataGateway
    ) async -> MetricCardData? {
        do {
            let interval = DateComponents(day: 1)
            let points: [StatisticsPoint]

            if metric.isCumulative {
                points = try await gateway.queryCumulativeStatistics(
                    type: metric.quantityType,
                    unit: metric.unit,
                    from: startDate,
                    to: endDate,
                    interval: interval
                )
            } else {
                points = try await gateway.queryStatistics(
                    type: metric.quantityType,
                    unit: metric.unit,
                    from: startDate,
                    to: endDate,
                    interval: interval
                )
            }

            let latestValue = points.last?.average ?? 0
            let trendValues = points.map { Double($0.average) }

            return MetricCardData(
                type: metric,
                currentValue: Double(latestValue),
                trendValues: trendValues,
                statisticsPoints: points
            )
        } catch {
            return nil
        }
    }

    // MARK: - Mock Data (for Simulator / no HealthKit)

    func loadMockData() {
        metrics = dashboardMetrics.map { metric in
            let mockValues = (0..<7).map { _ in
                Double.random(in: mockRange(for: metric))
            }
            return MetricCardData(
                type: metric,
                currentValue: mockValues.last ?? 0,
                trendValues: mockValues,
                statisticsPoints: []
            )
        }
    }

    private func mockRange(for metric: HealthMetricType) -> ClosedRange<Double> {
        switch metric {
        // Heart
        case .heartRate: 60...100
        case .heartRateVariability: 20...80
        case .restingHeartRate: 55...75
        case .walkingHeartRateAverage: 90...120
        case .bloodPressureSystolic: 110...140
        case .bloodPressureDiastolic: 70...90
        // Activity
        case .stepCount: 3000...12000
        case .activeEnergy: 200...600
        case .exerciseMinutes: 15...60
        case .standHours: 6...14
        case .distanceWalkingRunning: 2000...10000
        case .flightsClimbed: 2...15
        case .appleStandTime: 300...840
        // Metabolic
        case .bloodGlucose: 70...140
        case .bodyMass: 65...80
        case .bodyMassIndex: 20...30
        case .bodyFatPercentage: 15...35
        case .leanBodyMass: 45...65
        case .dietaryCarbohydrates: 100...300
        case .dietarySugar: 20...80
        case .dietaryFiber: 10...35
        case .dietaryProtein: 40...120
        case .dietaryFatTotal: 40...100
        // Respiratory
        case .oxygenSaturation: 94...100
        case .respiratoryRate: 12...20
        case .peakExpiratoryFlowRate: 300...600
        case .forcedVitalCapacity: 3.0...5.5
        // Sleep
        case .sleepDuration: 5...9
        case .sleepHeartRate: 50...65
        // Vitals
        case .bodyTemperature: 36.1...37.2
        case .basalBodyTemperature: 36.0...36.8
        case .bloodAlcoholContent: 0...0.05
        case .electrodermalActivity: 0.5...15.0
        // Hearing
        case .environmentalAudioExposure: 50...85
        case .headphoneAudioExposure: 55...90
        // Mobility
        case .walkingSpeed: 0.8...1.5
        case .walkingStepLength: 0.5...0.9
        case .walkingDoubleSupportPercentage: 20...35
        case .walkingAsymmetryPercentage: 3...15
        case .sixMinuteWalkTestDistance: 300...600
        case .stairAscentSpeed: 0.5...1.5
        case .stairDescentSpeed: 0.5...1.5
        // Symptoms
        case .numberOfTimesFallen: 0...2
        // Other
        case .waterIntake: 1.0...3.5
        case .mindfulMinutes: 0...30
        case .handwashingDuration: 10...25
        case .uvExposure: 0...8
        }
    }
}

// MARK: - Metric Card Data

struct MetricCardData: Identifiable, Sendable {
    let id = UUID()
    let type: HealthMetricType
    let currentValue: Double
    let trendValues: [Double]
    let statisticsPoints: [StatisticsPoint]

    var formattedValue: String {
        if type == .stepCount {
            return String(format: "%.0f", currentValue)
        }
        if type == .oxygenSaturation {
            return String(format: "%.1f", currentValue * 100)
        }
        return String(format: currentValue >= 100 ? "%.0f" : "%.1f", currentValue)
    }
}
