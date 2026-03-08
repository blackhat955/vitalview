import SwiftData
import Foundation

@Model
final class DashboardLayout {
    var id: UUID = UUID()
    var windowMetrics: [String] = []
    var spatialPositions: Data?
    var activeVisualizations: [String] = []
    var colorScheme: String = "system"

    var profile: UserProfile?

    init() {}
}
