import RealityKit
import Foundation

struct HealthMetricComponent: Component, Codable {
    var metricType: String
    var lastUpdated: Date = Date()
    var isAnimating: Bool = false
    var currentLOD: Int = 0
}
