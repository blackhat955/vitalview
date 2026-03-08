import RealityKit
import simd

struct AlertPulseSystem: System {
    static let query = EntityQuery(where: .has(AlertPulseComponent.self))

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        let dt = Float(context.deltaTime)

        for entity in context.entities(
            matching: Self.query, updatingSystemWhen: .rendering
        ) {
            guard var alert = entity.components[AlertPulseComponent.self],
                  alert.severity > 0
            else { continue }

            alert.pulsePhase += dt * alert.pulseSpeed

            let pulse = 1.0 + sin(alert.pulsePhase * .pi * 2) * 0.1 * Float(alert.severity)
            let scale = SIMD3<Float>(repeating: alert.baseScale * pulse)
            entity.transform.scale = scale

            entity.components[AlertPulseComponent.self] = alert
        }
    }
}
