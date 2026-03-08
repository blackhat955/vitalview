import Foundation
import Accelerate

struct CorrelationResult: Identifiable, Sendable {
    let id = UUID()
    let metricA: HealthMetricType
    let metricB: HealthMetricType
    let coefficient: Float
    let strength: CorrelationStrength
    let insight: String

    enum CorrelationStrength: String, Sendable {
        case strong = "Strong"
        case moderate = "Moderate"
        case weak = "Weak"
        case none = "None"

        init(coefficient: Float) {
            let abs = Swift.abs(coefficient)
            if abs >= 0.7 { self = .strong }
            else if abs >= 0.4 { self = .moderate }
            else if abs >= 0.2 { self = .weak }
            else { self = .none }
        }
    }
}

actor CorrelationEngine {

    private let gateway = HealthDataGateway()

    // Pearson correlation using Accelerate
    nonisolated func pearsonCorrelation(_ x: [Float], _ y: [Float]) -> Float {
        let count = min(x.count, y.count)
        guard count > 2 else { return 0 }

        let n = vDSP_Length(count)

        var meanX: Float = 0, meanY: Float = 0
        vDSP_meanv(x, 1, &meanX, n)
        vDSP_meanv(y, 1, &meanY, n)

        // Subtract means
        var xCentered = [Float](repeating: 0, count: count)
        var yCentered = [Float](repeating: 0, count: count)
        var negMeanX = -meanX, negMeanY = -meanY
        vDSP_vsadd(x, 1, &negMeanX, &xCentered, 1, n)
        vDSP_vsadd(y, 1, &negMeanY, &yCentered, 1, n)

        // Dot products
        var dotXY: Float = 0, dotXX: Float = 0, dotYY: Float = 0
        vDSP_dotpr(xCentered, 1, yCentered, 1, &dotXY, n)
        vDSP_dotpr(xCentered, 1, xCentered, 1, &dotXX, n)
        vDSP_dotpr(yCentered, 1, yCentered, 1, &dotYY, n)

        let denom = sqrt(dotXX * dotYY)
        guard denom > 0.0001 else { return 0 }
        return dotXY / denom
    }

    func analyzeCorrelations(metrics: [HealthMetricType: [Float]]) -> [CorrelationResult] {
        let types = Array(metrics.keys)
        var results: [CorrelationResult] = []

        for i in 0..<types.count {
            for j in (i + 1)..<types.count {
                let a = types[i], b = types[j]
                guard let valA = metrics[a], let valB = metrics[b] else { continue }

                let coeff = pearsonCorrelation(valA, valB)
                let strength = CorrelationResult.CorrelationStrength(coefficient: coeff)

                guard strength != .none else { continue }

                let insight = generateCorrelationInsight(
                    metricA: a, metricB: b, coefficient: coeff
                )

                results.append(CorrelationResult(
                    metricA: a, metricB: b,
                    coefficient: coeff,
                    strength: strength,
                    insight: insight
                ))
            }
        }

        return results.sorted { abs($0.coefficient) > abs($1.coefficient) }
    }

    private func generateCorrelationInsight(
        metricA: HealthMetricType,
        metricB: HealthMetricType,
        coefficient: Float
    ) -> String {
        let direction = coefficient > 0 ? "increases" : "decreases"
        let strength = CorrelationResult.CorrelationStrength(coefficient: coefficient)

        return "Your \(metricA.displayName) tends to go up when \(metricB.displayName) \(direction). (\(strength.rawValue) correlation: \(String(format: "%.2f", coefficient)))"
    }
}
