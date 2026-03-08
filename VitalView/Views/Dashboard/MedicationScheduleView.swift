import SwiftUI
import SwiftData

struct MedicationScheduleView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Medication> { $0.isActive },
           sort: \Medication.name) private var medications: [Medication]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Today's Medications")
                    .font(.headline)
                Spacer()
                Text(Date().formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if medications.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "pills.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("No medications scheduled")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 24)
                    Spacer()
                }
            } else {
                ForEach(medications) { med in
                    MedicationScheduleRow(medication: med)
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 16))
    }
}

struct MedicationScheduleRow: View {
    let medication: Medication
    @Environment(\.modelContext) private var modelContext
    @State private var loggedToday = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                logMedication()
            } label: {
                Image(systemName: loggedToday ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(loggedToday ? .green : .secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(medication.name)
                    .font(.subheadline.bold())
                    .strikethrough(loggedToday)
                Text("\(medication.dosage) \(medication.unit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(medication.frequency.replacingOccurrences(of: "_", with: " "))
                .font(.caption2)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.blue.opacity(0.15), in: Capsule())
        }
        .onAppear {
            checkIfLoggedToday()
        }
    }

    private func logMedication() {
        guard !loggedToday else { return }
        let log = MedicationLog(wasTaken: true)
        log.medication = medication
        modelContext.insert(log)
        loggedToday = true
    }

    private func checkIfLoggedToday() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        loggedToday = medication.logs?.contains { log in
            calendar.isDate(log.takenAt, inSameDayAs: today) && log.wasTaken
        } ?? false
    }
}
