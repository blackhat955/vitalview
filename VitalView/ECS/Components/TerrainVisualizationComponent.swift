import RealityKit

struct TerrainVisualizationComponent: Component, Codable {
    var heightScale: Float = 0.3
    var colorMode: String = "threshold"
    var animationPhase: Float = 0.0
    var targetHeightScale: Float = 0.3
}
