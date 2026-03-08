import SwiftUI
import HealthKit

@Observable
final class RiskAssessmentViewModel {
    var assessments: [RiskAssessment] = []
    var isLoading = false

    private let gateway = HealthDataGateway()
    private let engine = HealthRiskAssessmentEngine()

    func loadAssessments() async {
        isLoading = true
        defer { isLoading = false }

        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .day, value: -30, to: endDate)!

        let metricsToCheck: [HealthMetricType] = [
            .heartRate, .heartRateVariability, .restingHeartRate,
            .bloodPressureSystolic, .bloodPressureDiastolic,
            .bloodGlucose, .bodyMassIndex, .bodyFatPercentage,
            .stepCount, .activeEnergy, .oxygenSaturation,
            .respiratoryRate, .peakExpiratoryFlowRate,
            .environmentalAudioExposure, .headphoneAudioExposure,
            .walkingSpeed, .walkingAsymmetryPercentage,
            .walkingDoubleSupportPercentage, .numberOfTimesFallen,
        ]

        var snapshots: [HealthMetricType: HealthRiskAssessmentEngine.MetricSnapshot] = [:]

        await withTaskGroup(of: (HealthMetricType, HealthRiskAssessmentEngine.MetricSnapshot)?.self) { group in
            for metric in metricsToCheck {
                group.addTask { [gateway] in
                    do {
                        let series = try await gateway.queryTimeSeries(
                            type: metric.quantityType,
                            unit: metric.unit,
                            from: startDate,
                            to: endDate
                        )
                        guard series.count > 0 else { return nil }

                        let trendValues = series.values
                        let trend: Float
                        if trendValues.count >= 14 {
                            let firstHalf = trendValues.prefix(trendValues.count / 2)
                            let secondHalf = trendValues.suffix(trendValues.count / 2)
                            let firstAvg = firstHalf.reduce(0, +) / Float(firstHalf.count)
                            let secondAvg = secondHalf.reduce(0, +) / Float(secondHalf.count)
                            trend = secondAvg - firstAvg
                        } else {
                            trend = 0
                        }

                        return (metric, HealthRiskAssessmentEngine.MetricSnapshot(
                            type: metric,
                            average: series.meanValue,
                            latest: series.values.last ?? series.meanValue,
                            min: series.minValue,
                            max: series.maxValue,
                            trend: trend
                        ))
                    } catch {
                        return nil
                    }
                }
            }

            for await result in group {
                if let (metric, snapshot) = result {
                    snapshots[metric] = snapshot
                }
            }
        }

        // Fall back to mock if no real data
        if snapshots.isEmpty {
            snapshots = generateMockSnapshots()
        }

        assessments = await engine.assessRisks(metrics: snapshots)
    }

    private func generateMockSnapshots() -> [HealthMetricType: HealthRiskAssessmentEngine.MetricSnapshot] {
        [
            .heartRate: .init(type: .heartRate, average: 78, latest: 75, min: 55, max: 110, trend: 2),
            .heartRateVariability: .init(type: .heartRateVariability, average: 35, latest: 32, min: 18, max: 55, trend: -3),
            .restingHeartRate: .init(type: .restingHeartRate, average: 72, latest: 70, min: 65, max: 82, trend: 1),
            .bloodPressureSystolic: .init(type: .bloodPressureSystolic, average: 128, latest: 132, min: 118, max: 142, trend: 4),
            .bloodPressureDiastolic: .init(type: .bloodPressureDiastolic, average: 82, latest: 85, min: 75, max: 92, trend: 2),
            .bloodGlucose: .init(type: .bloodGlucose, average: 105, latest: 110, min: 78, max: 145, trend: 5),
            .bodyMassIndex: .init(type: .bodyMassIndex, average: 27.5, latest: 27.8, min: 27, max: 28, trend: 0.3),
            .stepCount: .init(type: .stepCount, average: 6200, latest: 5800, min: 2100, max: 11000, trend: -200),
            .activeEnergy: .init(type: .activeEnergy, average: 320, latest: 290, min: 150, max: 550, trend: -15),
            .oxygenSaturation: .init(type: .oxygenSaturation, average: 0.96, latest: 0.97, min: 0.92, max: 0.99, trend: 0),
            .respiratoryRate: .init(type: .respiratoryRate, average: 16, latest: 15, min: 13, max: 21, trend: 0),
            .environmentalAudioExposure: .init(type: .environmentalAudioExposure, average: 72, latest: 68, min: 45, max: 88, trend: 0),
            .headphoneAudioExposure: .init(type: .headphoneAudioExposure, average: 78, latest: 80, min: 60, max: 92, trend: 2),
            .walkingSpeed: .init(type: .walkingSpeed, average: 1.2, latest: 1.1, min: 0.9, max: 1.4, trend: -0.05),
            .walkingAsymmetryPercentage: .init(type: .walkingAsymmetryPercentage, average: 0.08, latest: 0.09, min: 0.05, max: 0.12, trend: 0),
        ]
    }
}
