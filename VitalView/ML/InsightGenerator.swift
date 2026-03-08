import Foundation

struct HealthInsight: Identifiable, Sendable {
    let id = UUID()
    let title: String
    let description: String
    let category: Category
    let severity: Severity
    let relatedMetrics: [HealthMetricType]
    let timestamp: Date = Date()

    enum Category: String, Sendable {
        case anomaly = "Anomaly"
        case trend = "Trend"
        case correlation = "Correlation"
        case achievement = "Achievement"

        var iconName: String {
            switch self {
            case .anomaly: "exclamationmark.triangle.fill"
            case .trend: "chart.line.uptrend.xyaxis"
            case .correlation: "arrow.triangle.branch"
            case .achievement: "star.fill"
            }
        }
    }

    enum Severity: Int, Sendable, Comparable {
        case info = 0
        case warning = 1
        case critical = 2

        static func < (lhs: Severity, rhs: Severity) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }
}

actor InsightGenerator {

    private let anomalyDetector = AnomalyDetector()
    private let correlationEngine = CorrelationEngine()

    func generateInsights(
        metricData: [HealthMetricType: (series: SIMDHealthTimeSeries, dates: [Date])]
    ) async -> [HealthInsight] {
        var insights: [HealthInsight] = []

        // 1. Anomaly-based insights
        for (type, data) in metricData {
            let anomalies = anomalyDetector.detectAnomalies(
                in: data.series,
                metricType: type,
                dates: data.dates
            )
            for anomaly in anomalies.prefix(3) {
                insights.append(HealthInsight(
                    title: "\(anomaly.severity.label) \(type.displayName) Alert",
                    description: anomaly.description,
                    category: .anomaly,
                    severity: anomaly.severity == .severe ? .critical : .warning,
                    relatedMetrics: [type]
                ))
            }
        }

        // 2. Trend-based insights
        for (type, data) in metricData {
            let trend = anomalyDetector.detectTrendShifts(values: data.series.values)
            if trend.direction != .stable {
                insights.append(HealthInsight(
                    title: "\(type.displayName) \(trend.direction.rawValue)",
                    description: trend.description,
                    category: .trend,
                    severity: abs(trend.changePercent) > 15 ? .warning : .info,
                    relatedMetrics: [type]
                ))
            }
        }

        // 3. Correlation-based insights
        let metricValues = metricData.mapValues { $0.series.values }
        let correlations = await correlationEngine.analyzeCorrelations(metrics: metricValues)
        for corr in correlations.prefix(5) {
            insights.append(HealthInsight(
                title: "\(corr.metricA.displayName) & \(corr.metricB.displayName)",
                description: corr.insight,
                category: .correlation,
                severity: corr.strength == .strong ? .warning : .info,
                relatedMetrics: [corr.metricA, corr.metricB]
            ))
        }

        // 4. Achievement insights
        if let steps = metricData[.stepCount] {
            let recent = steps.series.values.suffix(7)
            let daysOver10k = recent.filter { $0 >= 10000 }.count
            if daysOver10k >= 5 {
                insights.append(HealthInsight(
                    title: "Step Goal Champion",
                    description: "You hit 10,000+ steps \(daysOver10k) out of the last 7 days. Keep it up!",
                    category: .achievement,
                    severity: .info,
                    relatedMetrics: [.stepCount]
                ))
            }
        }

        return insights.sorted { $0.severity > $1.severity }
    }
}
