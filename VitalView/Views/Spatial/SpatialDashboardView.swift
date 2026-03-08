import SwiftUI
import RealityKit

struct SpatialDashboardView: View {
    @State private var viewModel = DashboardViewModel()

    var body: some View {
        RealityView { content in
            let root = Entity()
            root.name = "SpatialDashboard"
            content.add(root)
        } update: { content in
            guard let root = content.entities.first(where: { $0.name == "SpatialDashboard" }) else { return }

            // Remove old orbs
            root.children.removeAll()

            let metrics = viewModel.metrics
            let count = metrics.count
            guard count > 0 else { return }

            // Arrange orbs in a curved arc
            let radius: Float = 0.5
            let angleSpan: Float = .pi * 0.6
            let startAngle: Float = -.pi / 2 - angleSpan / 2

            for (index, metric) in metrics.enumerated() {
                let angle = startAngle + angleSpan * Float(index) / Float(max(count - 1, 1))
                let x = radius * cos(angle)
                let z = radius * sin(angle)
                let y: Float = 0.1

                let orb = createMetricOrb(for: metric)
                orb.position = SIMD3<Float>(x, y, z)
                root.addChild(orb)
            }
        }
        .withSpatialGestures()
        .task {
            await viewModel.requestAuthorization()
        }
    }

    private func createMetricOrb(for metric: MetricCardData) -> Entity {
        let entity = Entity()
        entity.name = "orb_\(metric.type.rawValue)"

        // Sphere mesh
        let sphereRadius: Float = 0.04
        let mesh = MeshResource.generateSphere(radius: sphereRadius)
        let color = orbColor(for: metric)
        var material = SimpleMaterial()
        material.color = .init(tint: color)
        material.roughness = 0.3
        material.metallic = 0.1

        let modelEntity = ModelEntity(mesh: mesh, materials: [material])
        entity.addChild(modelEntity)

        // Add components for ECS systems
        entity.components.set(HealthMetricComponent(
            metricType: metric.type.rawValue
        ))

        // Pulse alert orbs
        let severity = alertSeverity(for: metric)
        if severity > 0 {
            entity.components.set(AlertPulseComponent(
                severity: severity,
                pulseSpeed: 1.5,
                baseScale: 1.0
            ))
        }

        // Make tappable
        let collision = CollisionComponent(shapes: [.generateSphere(radius: sphereRadius * 1.5)])
        entity.components.set(collision)
        entity.components.set(InputTargetComponent())

        return entity
    }

    private func orbColor(for metric: MetricCardData) -> UIColor {
        let severity = alertSeverity(for: metric)
        switch severity {
        case 2: return .systemRed
        case 1: return .systemYellow
        default: return .systemGreen
        }
    }

    private func alertSeverity(for metric: MetricCardData) -> Int {
        // Simple threshold check for demo
        switch metric.type {
        case .heartRate:
            if metric.currentValue > 100 || metric.currentValue < 50 { return 2 }
            if metric.currentValue > 90 || metric.currentValue < 55 { return 1 }
        case .bloodGlucose:
            if metric.currentValue > 180 || metric.currentValue < 54 { return 2 }
            if metric.currentValue > 140 || metric.currentValue < 70 { return 1 }
        case .oxygenSaturation:
            if metric.currentValue < 0.90 { return 2 }
            if metric.currentValue < 0.94 { return 1 }
        default: break
        }
        return 0
    }
}
