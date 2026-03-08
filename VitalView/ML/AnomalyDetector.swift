import Foundation
import Accelerate

struct Anomaly: Identifiable, Sendable {
    let id = UUID()
    let metricType: HealthMetricType
    let date: Date
    let value: Float
    let expectedRange: ClosedRange<Float>
    let severity: Severity
    let description: String

    enum Severity: Int, Comparable, Sendable {
        case mild = 1
        case moderate = 2
        case severe = 3

        static func < (lhs: Severity, rhs: Severity) -> Bool {
            lhs.rawValue < rhs.rawValue
        }

        var label: String {
            switch self {
            case .mild: "Mild"
            case .moderate: "Moderate"
            case .severe: "Severe"
            }
        }
    }
}

actor AnomalyDetector {

    // Z-score based anomaly detection using Accelerate
    nonisolated func detectAnomalies(
        in series: SIMDHealthTimeSeries,
        metricType: HealthMetricType,
        dates: [Date]
    ) -> [Anomaly] {
        guard series.count > 5, series.stdDev > 0 else { return [] }

        let mean = series.meanValue
        let std = series.stdDev
        var anomalies: [Anomaly] = []

        // Compute z-scores using Accelerate
        var zScores = [Float](repeating: 0, count: series.count)
        var negMean = -mean
        vDSP_vsadd(series.values, 1, &negMean, &zScores, 1, vDSP_Length(series.count))
        var invStd = 1.0 / std
        vDSP_vsmul(zScores, 1, &invStd, &zScores, 1, vDSP_Length(series.count))

        let mildThreshold: Float = 2.0
        let moderateThreshold: Float = 2.5
        let severeThreshold: Float = 3.0

        for i in 0..<series.count {
            let absZ = abs(zScores[i])
            guard absZ >= mildThreshold else { continue }

            let severity: Anomaly.Severity
            if absZ >= severeThreshold { severity = .severe }
            else if absZ >= moderateThreshold { severity = .moderate }
            else { severity = .mild }

            let date = i < dates.count ? dates[i] : Date()
            let value = series.values[i]
            let expectedLow = mean - mildThreshold * std
            let expectedHigh = mean + mildThreshold * std
            let direction = value > mean ? "unusually high" : "unusually low"

            anomalies.append(Anomaly(
                metricType: metricType,
                date: date,
                value: value,
                expectedRange: expectedLow...expectedHigh,
                severity: severity,
                description: "Your \(metricType.displayName) was \(direction) at \(String(format: "%.1f", value)) \(metricType.unitLabel) on \(date.formatted(.dateTime.month(.abbreviated).day()))."
            ))
        }

        return anomalies.sorted { $0.severity > $1.severity }
    }

    // Moving average deviation — detects trend shifts
    nonisolated func detectTrendShifts(
        values: [Float],
        windowSize: Int = 7
    ) -> TrendAnalysis {
        guard values.count >= windowSize * 2 else {
            return TrendAnalysis(direction: .stable, changePercent: 0, description: "Not enough data for trend analysis.")
        }

        let recentStart = values.count - windowSize
        let previousStart = recentStart - windowSize

        // Recent window average
        var recentMean: Float = 0
        values.withUnsafeBufferPointer { buf in
            vDSP_meanv(buf.baseAddress! + recentStart, 1, &recentMean, vDSP_Length(windowSize))
        }

        // Previous window average
        var previousMean: Float = 0
        values.withUnsafeBufferPointer { buf in
            vDSP_meanv(buf.baseAddress! + previousStart, 1, &previousMean, vDSP_Length(windowSize))
        }

        guard previousMean != 0 else {
            return TrendAnalysis(direction: .stable, changePercent: 0, description: "Baseline data insufficient.")
        }

        let changePercent = ((recentMean - previousMean) / abs(previousMean)) * 100

        let direction: TrendAnalysis.Direction
        if changePercent > 5 { direction = .increasing }
        else if changePercent < -5 { direction = .decreasing }
        else { direction = .stable }

        let desc: String
        switch direction {
        case .increasing:
            desc = "Trending up by \(String(format: "%.1f", changePercent))% over the last \(windowSize) days."
        case .decreasing:
            desc = "Trending down by \(String(format: "%.1f", abs(changePercent)))% over the last \(windowSize) days."
        case .stable:
            desc = "Holding steady over the last \(windowSize) days."
        }

        return TrendAnalysis(direction: direction, changePercent: changePercent, description: desc)
    }
}

struct TrendAnalysis: Sendable {
    let direction: Direction
    let changePercent: Float
    let description: String

    enum Direction: String, Sendable {
        case increasing = "Increasing"
        case decreasing = "Decreasing"
        case stable = "Stable"

        var iconName: String {
            switch self {
            case .increasing: "arrow.up.right"
            case .decreasing: "arrow.down.right"
            case .stable: "arrow.right"
            }
        }
    }
}
