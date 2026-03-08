import SwiftData
import Foundation

@Model
final class UserProfile {
    var id: UUID = UUID()
    var displayName: String = ""
    var dateOfBirth: Date?
    var primaryConditions: [String] = []
    var createdAt: Date = Date()

    var dashboardLayout: DashboardLayout?

    init(displayName: String = "") {
        self.displayName = displayName
    }
}
