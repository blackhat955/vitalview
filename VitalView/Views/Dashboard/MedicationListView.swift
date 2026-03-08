import SwiftUI
import SwiftData

struct MedicationListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Medication> { $0.isActive },
           sort: \Medication.name) private var medications: [Medication]

    @State private var showingAddSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Text("Medications")
                        .font(.title2.bold())
                    Spacer()
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label("Add", systemImage: "plus.circle.fill")
                    }
                }
                .padding(.horizontal)

                if medications.isEmpty {
                    ContentUnavailableView(
                        "No Medications",
                        systemImage: "pills.fill",
                        description: Text("Tap + to add your medications.")
                    )
                    .padding(.top, 60)
                } else {
                    ForEach(medications) { med in
                        MedicationRow(medication: med)
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .sheet(isPresented: $showingAddSheet) {
            AddMedicationView()
        }
    }
}

// MARK: - Medication Row

struct MedicationRow: View {
    let medication: Medication
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "pills.fill")
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 44, height: 44)
                .background(.blue.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(medication.name)
                    .font(.headline)
                Text("\(medication.dosage) \(medication.unit) - \(medication.frequency)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Log") {
                let log = MedicationLog(wasTaken: true)
                log.medication = medication
                modelContext.insert(log)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
    }
}

// MARK: - Add Medication Sheet

struct AddMedicationView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var dosage = ""
    @State private var unit = "mg"
    @State private var frequency = "daily"

    private let units = ["mg", "g", "mL", "IU", "mcg"]
    private let frequencies = ["daily", "twice_daily", "weekly", "as_needed"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Medication Details") {
                    TextField("Name", text: $name)
                    TextField("Dosage", text: $dosage)
                    Picker("Unit", selection: $unit) {
                        ForEach(units, id: \.self) { Text($0) }
                    }
                    Picker("Frequency", selection: $frequency) {
                        ForEach(frequencies, id: \.self) { Text($0.replacingOccurrences(of: "_", with: " ").capitalized) }
                    }
                }
            }
            .navigationTitle("Add Medication")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let med = Medication(name: name, dosage: dosage)
                        med.unit = unit
                        med.frequency = frequency
                        modelContext.insert(med)
                        dismiss()
                    }
                    .disabled(name.isEmpty || dosage.isEmpty)
                }
            }
        }
    }
}
