import SwiftData
import Foundation

@Model
final class MedicationLog {
    var id: UUID = UUID()
    var takenAt: Date = Date()
    var wasTaken: Bool = true
    var skipReason: String?

    var medication: Medication?

    init(wasTaken: Bool = true) {
        self.wasTaken = wasTaken
    }
}
