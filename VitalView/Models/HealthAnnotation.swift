import SwiftData
import Foundation

@Model
final class HealthAnnotation {
    var id: UUID = UUID()
    var metricType: String = ""
    var timestamp: Date = Date()
    var note: String = ""
    var tags: [String] = []
    var severity: Int = 0

    init(metricType: String, note: String) {
        self.metricType = metricType
        self.note = note
    }
}
