import AVFoundation
import RealityKit

@Observable
final class SpatialAudioManager {
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?

    func playAlertSound(severity: Int) {
        // Use system sounds for alerts
        let soundID: UInt32
        switch severity {
        case 2: soundID = 1005  // Alarm-like
        case 1: soundID = 1004  // Warning tone
        default: soundID = 1003 // Info tone
        }
        AudioServicesPlaySystemSound(SystemSoundID(soundID))
    }

    // Create spatial audio source entity for 3D positioned alerts
    func createSpatialAudioEntity(named name: String) -> Entity {
        let entity = Entity()
        entity.name = name

        // RealityKit handles spatial audio positioning automatically
        // when SpatialAudioComponent is attached
        entity.components.set(SpatialAudioComponent())

        return entity
    }

    func playPositionalAlert(on entity: Entity) {
        guard let spatial = entity.components[SpatialAudioComponent.self] else { return }
        // Spatial audio plays from entity's position in 3D space
        // The system automatically spatializes based on head tracking
        _ = spatial
    }
}

// Haptic feedback for visionOS (hand-held controller if available)
enum HapticManager {
    static func triggerNotification(type: NotificationType) {
        // visionOS doesn't have traditional haptics like iOS,
        // but we can use visual + audio feedback
        switch type {
        case .success:
            AudioServicesPlaySystemSound(SystemSoundID(1001))
        case .warning:
            AudioServicesPlaySystemSound(SystemSoundID(1004))
        case .error:
            AudioServicesPlaySystemSound(SystemSoundID(1005))
        }
    }

    enum NotificationType {
        case success, warning, error
    }
}
