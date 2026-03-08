import RealityKit

struct TerrainAnimationSystem: System {
    static let query = EntityQuery(where: .has(TerrainVisualizationComponent.self))

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        let dt = Float(context.deltaTime)

        for entity in context.entities(
            matching: Self.query, updatingSystemWhen: .rendering
        ) {
            guard var terrain = entity.components[TerrainVisualizationComponent.self]
            else { continue }

            terrain.heightScale += (terrain.targetHeightScale - terrain.heightScale) * dt * 3.0
            terrain.animationPhase += dt * 0.5

            entity.components[TerrainVisualizationComponent.self] = terrain
        }
    }
}
