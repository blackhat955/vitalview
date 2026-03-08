import RealityKit

struct AlertPulseComponent: Component, Codable {
    var severity: Int = 0
    var pulseSpeed: Float = 1.0
    var pulsePhase: Float = 0.0
    var baseScale: Float = 1.0
}
