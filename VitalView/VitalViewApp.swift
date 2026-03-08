import SwiftUI
import SwiftData
import RealityKit

@main
struct VitalViewApp: App {

    @State private var appModel = AppModel()

    let modelContainer: ModelContainer

    init() {
        // Register ECS components and systems
        HealthMetricComponent.registerComponent()
        TerrainVisualizationComponent.registerComponent()
        AlertPulseComponent.registerComponent()
        TerrainAnimationSystem.registerSystem()
        AlertPulseSystem.registerSystem()

        do {
            let schema = Schema([
                UserProfile.self,
                DashboardLayout.self,
                Medication.self,
                MedicationLog.self,
                HealthAnnotation.self,
                AlertThreshold.self,
            ])

            let config = ModelConfiguration(
                "VitalView",
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true
            )

            modelContainer = try ModelContainer(
                for: schema,
                configurations: [config]
            )
        } catch {
            fatalError("Failed to initialize ModelContainer: \(error)")
        }
    }

    var body: some SwiftUI.Scene {
        WindowGroup {
            ContentView()
                .environment(appModel)
        }
        .modelContainer(modelContainer)

        // Volumetric spatial dashboard
        WindowGroup(id: "spatial-dashboard") {
            SpatialDashboardView()
                .environment(appModel)
        }
        .windowStyle(.volumetric)
        .defaultSize(width: 1.0, height: 0.8, depth: 0.6, in: .meters)
        .modelContainer(modelContainer)

        // Immersive health landscape
        ImmersiveSpace(id: appModel.immersiveSpaceID) {
            HealthLandscapeView()
                .environment(appModel)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    appModel.immersiveSpaceState = .closed
                }
        }
        .immersionStyle(selection: .constant(.full), in: .full)
    }
}
