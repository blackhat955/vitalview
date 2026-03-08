import SwiftUI
import SwiftData

struct AlertThresholdsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \AlertThreshold.metricType) private var thresholds: [AlertThreshold]

    @State private var showingAddSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Text("Alert Thresholds")
                        .font(.title2.bold())
                    Spacer()
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label("Add", systemImage: "plus.circle.fill")
                    }
                }
                .padding(.horizontal)

                if thresholds.isEmpty {
                    ContentUnavailableView(
                        "No Alerts Set",
                        systemImage: "bell.badge.fill",
                        description: Text("Set thresholds to get spatial alerts when metrics go out of range.")
                    )
                    .padding(.top, 60)
                } else {
                    ForEach(thresholds) { threshold in
                        AlertThresholdRow(threshold: threshold)
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .sheet(isPresented: $showingAddSheet) {
            AddAlertThresholdView()
        }
    }
}

struct AlertThresholdRow: View {
    @Bindable var threshold: AlertThreshold

    var body: some View {
        HStack(spacing: 16) {
            let metric = HealthMetricType(rawValue: threshold.metricType)
            Image(systemName: metric?.iconName ?? "bell.fill")
                .font(.title2)
                .foregroundStyle(.orange)
                .frame(width: 44, height: 44)
                .background(.orange.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(metric?.displayName ?? threshold.metricType)
                    .font(.headline)
                HStack(spacing: 12) {
                    if let low = threshold.lowerBound {
                        Text("Low: \(low, specifier: "%.1f")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let high = threshold.upperBound {
                        Text("High: \(high, specifier: "%.1f")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            Toggle("", isOn: $threshold.isEnabled)
                .labelsHidden()
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
    }
}

struct AddAlertThresholdView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var selectedMetric: HealthMetricType = .heartRate
    @State private var lowerBound = ""
    @State private var upperBound = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Metric") {
                    Picker("Metric", selection: $selectedMetric) {
                        ForEach(HealthMetricType.allCases) { metric in
                            Text(metric.displayName).tag(metric)
                        }
                    }
                }
                Section("Thresholds") {
                    TextField("Lower Bound (optional)", text: $lowerBound)
                    TextField("Upper Bound (optional)", text: $upperBound)
                }
            }
            .navigationTitle("Add Alert")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let alert = AlertThreshold(metricType: selectedMetric.rawValue)
                        alert.lowerBound = Double(lowerBound)
                        alert.upperBound = Double(upperBound)
                        modelContext.insert(alert)
                        dismiss()
                    }
                    .disabled(lowerBound.isEmpty && upperBound.isEmpty)
                }
            }
        }
    }
}
