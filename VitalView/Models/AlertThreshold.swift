import SwiftData
import Foundation

@Model
final class AlertThreshold {
    var id: UUID = UUID()
    var metricType: String = ""
    var upperBound: Double?
    var lowerBound: Double?
    var isEnabled: Bool = true
    var notificationStyle: String = "spatial"

    init(metricType: String) {
        self.metricType = metricType
    }
}
