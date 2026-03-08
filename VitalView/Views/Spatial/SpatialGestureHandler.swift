import SwiftUI
import RealityKit

struct SpatialGestureHandler: ViewModifier {
    @State private var selectedEntity: Entity?
    @State private var showingDetail = false
    @State private var detailMetricType: String = ""

    func body(content: Content) -> some View {
        content
            .gesture(tapGesture)
            .gesture(magnifyGesture)
            .sheet(isPresented: $showingDetail) {
                if let metric = HealthMetricType(rawValue: detailMetricType) {
                    MetricDetailView(metricType: metric)
                        .frame(minWidth: 400, minHeight: 500)
                }
            }
    }

    // MARK: - Tap to select / show detail

    private var tapGesture: some Gesture {
        SpatialTapGesture()
            .targetedToAnyEntity()
            .onEnded { value in
                let entity = value.entity
                selectedEntity = entity

                if let metricComponent = entity.components[HealthMetricComponent.self] {
                    detailMetricType = metricComponent.metricType
                    showingDetail = true
                }

                animateSelection(entity)
            }
    }

    // MARK: - Pinch to scale

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .targetedToAnyEntity()
            .onChanged { value in
                let entity = value.entity
                let scale = Float(value.magnification)
                let clampedScale = max(0.5, min(3.0, scale))
                entity.transform.scale = SIMD3<Float>(repeating: clampedScale)

                if var terrain = entity.components[TerrainVisualizationComponent.self] {
                    terrain.targetHeightScale = 0.15 * clampedScale
                    entity.components[TerrainVisualizationComponent.self] = terrain
                }
            }
    }

    // MARK: - Animation

    private func animateSelection(_ entity: Entity) {
        let originalScale = entity.transform.scale
        let popScale = originalScale * 1.15

        entity.transform.scale = popScale
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            entity.transform.scale = originalScale
        }
    }
}

extension View {
    func withSpatialGestures() -> some View {
        modifier(SpatialGestureHandler())
    }
}
