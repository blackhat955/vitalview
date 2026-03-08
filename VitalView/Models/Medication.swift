import SwiftData
import Foundation

@Model
final class Medication {
    var id: UUID = UUID()
    var name: String = ""
    var dosage: String = ""
    var unit: String = "mg"
    var frequency: String = "daily"
    var scheduledTimes: [Date] = []
    var startDate: Date = Date()
    var endDate: Date?
    var notes: String = ""
    var isActive: Bool = true

    var logs: [MedicationLog]?

    init(name: String, dosage: String) {
        self.name = name
        self.dosage = dosage
    }
}
