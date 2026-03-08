import SwiftUI

struct ContentView: View {

    @Environment(AppModel.self) private var appModel
    @State private var viewModel = DashboardViewModel()
    @State private var selectedTab: DashboardTab = .overview
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        if !hasCompletedOnboarding {
            OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
        } else {
            mainTabView
        }
    }

    private var mainTabView: some View {
        TabView(selection: $selectedTab) {
            Tab("Overview", systemImage: "square.grid.2x2.fill", value: .overview) {
                NavigationStack {
                    overviewGrid
                }
            }
            Tab("Heart", systemImage: "heart.fill", value: .heart) {
                NavigationStack {
                    filteredGrid(types: HealthMetricType.metrics(for: .heart))
                        .navigationTitle("Heart")
                }
            }
            Tab("Activity", systemImage: "figure.run", value: .activity) {
                NavigationStack {
                    filteredGrid(types: HealthMetricType.metrics(for: .activity))
                        .navigationTitle("Activity")
                }
            }
            Tab("Body", systemImage: "figure.stand", value: .metabolic) {
                NavigationStack {
                    filteredGrid(types: HealthMetricType.metrics(for: .metabolic))
                        .navigationTitle("Body & Nutrition")
                }
            }
            Tab("Sleep", systemImage: "bed.double.fill", value: .sleep) {
                NavigationStack {
                    filteredGrid(types: HealthMetricType.metrics(for: .sleep))
                        .navigationTitle("Sleep")
                }
            }
            Tab("Respiratory", systemImage: "lungs.fill", value: .respiratory) {
                NavigationStack {
                    filteredGrid(types: HealthMetricType.metrics(for: .respiratory))
                        .navigationTitle("Respiratory")
                }
            }
            Tab("Mobility", systemImage: "figure.walk.motion", value: .mobility) {
                NavigationStack {
                    filteredGrid(types: HealthMetricType.metrics(for: .mobility))
                        .navigationTitle("Mobility")
                }
            }
            Tab("Health AI", systemImage: "brain.head.profile.fill", value: .healthAI) {
                NavigationStack {
                    HealthAITabView(metrics: viewModel.metrics)
                }
            }
            Tab("Meds", systemImage: "pills.fill", value: .medications) {
                NavigationStack {
                    MedicationListView()
                        .navigationTitle("Medications")
                }
            }
            Tab("Settings", systemImage: "gearshape.fill", value: .settings) {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .task {
            await viewModel.requestAuthorization()
        }
    }

    // MARK: - Overview Grid

    private var overviewGrid: some View {
        ScrollView {
            VStack(spacing: 20) {
                DashboardHeaderView(
                    isLoading: viewModel.isLoading,
                    errorMessage: viewModel.errorMessage
                )

                LazyVGrid(
                    columns: [
                        GridItem(.adaptive(minimum: 280, maximum: 400), spacing: 16)
                    ],
                    spacing: 16
                ) {
                    ForEach(viewModel.metrics) { metric in
                        NavigationLink(value: metric.type) {
                            MetricCardView(data: metric)
                                .metricAccessibility(
                                    name: metric.type.displayName,
                                    value: metric.formattedValue,
                                    unit: metric.type.unitLabel
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                MedicationScheduleView()
            }
            .padding()
        }
        .navigationTitle("VitalView")
        .navigationDestination(for: HealthMetricType.self) { metricType in
            MetricDetailView(metricType: metricType)
        }
        .refreshable {
            await viewModel.loadAllMetrics()
        }
    }

    private func filteredGrid(types: [HealthMetricType]) -> some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 280, maximum: 400), spacing: 16)],
                spacing: 16
            ) {
                ForEach(viewModel.metrics.filter { types.contains($0.type) }) { metric in
                    NavigationLink(value: metric.type) {
                        MetricCardView(data: metric)
                            .metricAccessibility(
                                name: metric.type.displayName,
                                value: metric.formattedValue,
                                unit: metric.type.unitLabel
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .navigationDestination(for: HealthMetricType.self) { metricType in
            MetricDetailView(metricType: metricType)
        }
    }
}

enum DashboardTab: Hashable {
    case overview, heart, activity, metabolic, sleep, respiratory
    case mobility, healthAI, medications, settings
}

// MARK: - Combined Health AI Tab

struct HealthAITabView: View {
    var metrics: [MetricCardData] = []
    @State private var selectedSection: HealthAISection = .risk

    enum HealthAISection: String, CaseIterable {
        case risk = "Risk"
        case insights = "Insights"
        case qa = "Ask AI"
        case alerts = "Alerts"
        case report = "Report"
        case correlations = "Correlate"
        case bodyTwin = "Body 3D"
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HealthAISection.allCases, id: \.self) { section in
                        Button {
                            withAnimation { selectedSection = section }
                        } label: {
                            Text(section.rawValue)
                                .font(.subheadline.weight(selectedSection == section ? .bold : .regular))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    selectedSection == section ? AnyShapeStyle(.blue.gradient) : AnyShapeStyle(.regularMaterial),
                                    in: Capsule()
                                )
                                .foregroundStyle(selectedSection == section ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            switch selectedSection {
            case .risk:
                RiskAssessmentView()
            case .insights:
                InsightsView()
            case .qa:
                HealthQAView(metrics: metrics)
            case .alerts:
                SmartAlertsView(metrics: metrics)
            case .report:
                DoctorReportView(metrics: metrics)
            case .correlations:
                CorrelationsTimelineView(metrics: metrics)
            case .bodyTwin:
                BodyDigitalTwinView(metrics: metrics)
            }
        }
        .navigationTitle("Health AI")
    }
}

#Preview(windowStyle: .automatic) {
    ContentView()
        .environment(AppModel())
}
