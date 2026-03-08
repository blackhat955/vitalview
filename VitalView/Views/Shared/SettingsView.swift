import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("preferredColorScheme") private var preferredColorScheme = "system"
    @AppStorage("enableSpatialAudio") private var enableSpatialAudio = true
    @AppStorage("enableAlertNotifications") private var enableAlertNotifications = true
    @AppStorage("highContrastMode") private var highContrastMode = false

    @State private var showingProfileEditor = false

    var body: some View {
        Form {
            Section("Profile") {
                if let profile = profiles.first {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.title)
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading) {
                            Text(profile.displayName.isEmpty ? "Set up profile" : profile.displayName)
                                .font(.headline)
                            if !profile.primaryConditions.isEmpty {
                                Text(profile.primaryConditions.joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Button("Edit Profile") {
                    showingProfileEditor = true
                }
            }

            Section("Appearance") {
                Picker("Color Scheme", selection: $preferredColorScheme) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                Toggle("High Contrast Mode", isOn: $highContrastMode)
            }

            Section("Notifications") {
                Toggle("Alert Notifications", isOn: $enableAlertNotifications)
                Toggle("Spatial Audio Alerts", isOn: $enableSpatialAudio)
            }

            Section("Data") {
                NavigationLink("Health Data Permissions") {
                    HealthPermissionsView()
                }
                Button("Reset Onboarding") {
                    hasCompletedOnboarding = false
                }
                .foregroundStyle(.orange)
            }

            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Privacy")
                    Spacer()
                    Text("All health data stays on device")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showingProfileEditor) {
            ProfileEditorView()
        }
        .task {
            ensureProfileExists()
        }
    }

    private func ensureProfileExists() {
        if profiles.isEmpty {
            let profile = UserProfile(displayName: "")
            modelContext.insert(profile)
        }
    }
}

// MARK: - Profile Editor

struct ProfileEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]

    @State private var displayName = ""
    @State private var selectedConditions: Set<String> = []

    private let conditions = [
        "Diabetes Type 1", "Diabetes Type 2", "Hypertension",
        "Heart Disease", "Asthma", "COPD", "Obesity"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Display Name", text: $displayName)
                }

                Section("Conditions (optional)") {
                    ForEach(conditions, id: \.self) { condition in
                        Toggle(condition, isOn: Binding(
                            get: { selectedConditions.contains(condition) },
                            set: { isOn in
                                if isOn { selectedConditions.insert(condition) }
                                else { selectedConditions.remove(condition) }
                            }
                        ))
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let profile = profiles.first {
                            profile.displayName = displayName
                            profile.primaryConditions = Array(selectedConditions)
                        }
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let profile = profiles.first {
                    displayName = profile.displayName
                    selectedConditions = Set(profile.primaryConditions)
                }
            }
        }
    }
}

// MARK: - Health Permissions

struct HealthPermissionsView: View {
    var body: some View {
        List {
            Section {
                Text("VitalView reads the following health data from Apple Health. This data never leaves your device.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Data Types") {
                ForEach(HealthMetricType.allCases) { metric in
                    HStack {
                        Image(systemName: metric.iconName)
                            .foregroundStyle(.blue)
                            .frame(width: 30)
                        Text(metric.displayName)
                        Spacer()
                        Text("Read Only")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Privacy") {
                Label("Health data is read-only", systemImage: "lock.shield.fill")
                Label("Data stays on your device", systemImage: "iphone.gen3")
                Label("Only preferences sync via iCloud", systemImage: "icloud.fill")
                Label("No third-party analytics", systemImage: "hand.raised.fill")
            }
        }
        .navigationTitle("Health Permissions")
    }
}
