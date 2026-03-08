import RealityKit
import UIKit
import SwiftUI

// MARK: - Body Model

struct BodyModel {
    let root: Entity
    let head: ModelEntity
    let brain: ModelEntity
    let torso: ModelEntity
    let heart: ModelEntity
    let leftLung: ModelEntity
    let rightLung: ModelEntity
    let stomach: ModelEntity
    let leftUpperArm: ModelEntity
    let rightUpperArm: ModelEntity
    let leftLowerArm: ModelEntity
    let rightLowerArm: ModelEntity
    let leftUpperLeg: ModelEntity
    let rightUpperLeg: ModelEntity
    let leftLowerLeg: ModelEntity
    let rightLowerLeg: ModelEntity

    var allParts: [ModelEntity] {
        [head, brain, torso, heart, leftLung, rightLung, stomach,
         leftUpperArm, rightUpperArm, leftLowerArm, rightLowerArm,
         leftUpperLeg, rightUpperLeg, leftLowerLeg, rightLowerLeg]
    }

    func entity(named name: String) -> ModelEntity? {
        allParts.first(where: { $0.name == name })
    }
}

// MARK: - Body Part Info

struct BodyPartInfo: Identifiable {
    let id = UUID()
    let name: String
    let metrics: [HealthMetricType]
    let status: BodyPartStatus
    let details: String
}

enum BodyPartStatus: String {
    case healthy = "Healthy"
    case watch = "Watch"
    case concern = "Concern"

    var color: Color {
        switch self {
        case .healthy: .green
        case .watch: .yellow
        case .concern: .red
        }
    }
}

// MARK: - Body Model Builder

struct BodyModelBuilder {

    // Standard neutral color
    private static let neutralColor: UIColor = UIColor(red: 0.75, green: 0.82, blue: 0.88, alpha: 1.0)

    static func build() -> BodyModel {
        let root = Entity()
        root.name = "body_root"

        // Head
        let head = makeEntity(name: "head", mesh: .generateSphere(radius: 0.08), color: neutralColor)
        head.position = [0, 0.52, 0]

        // Brain (inside head, slightly smaller)
        let brain = makeEntity(name: "brain", mesh: .generateSphere(radius: 0.05), color: UIColor.systemPurple.withAlphaComponent(0.6))
        brain.position = [0, 0.54, 0]

        // Neck
        let neck = makeEntity(name: "neck", mesh: .generateCylinder(height: 0.05, radius: 0.025), color: neutralColor)
        neck.position = [0, 0.43, 0]

        // Torso
        let torso = makeEntity(name: "torso", mesh: .generateBox(width: 0.22, height: 0.28, depth: 0.12, cornerRadius: 0.03), color: neutralColor)
        torso.position = [0, 0.26, 0]

        // Heart (inside torso, left-center)
        let heart = makeEntity(name: "heart", mesh: .generateSphere(radius: 0.025), color: UIColor.systemRed.withAlphaComponent(0.8))
        heart.position = [0.03, 0.34, 0.04]

        // Lungs
        let leftLung = makeEntity(name: "leftLung", mesh: .generateBox(width: 0.06, height: 0.1, depth: 0.08, cornerRadius: 0.025), color: UIColor.systemCyan.withAlphaComponent(0.5))
        leftLung.position = [-0.05, 0.32, 0.01]

        let rightLung = makeEntity(name: "rightLung", mesh: .generateBox(width: 0.06, height: 0.1, depth: 0.08, cornerRadius: 0.025), color: UIColor.systemCyan.withAlphaComponent(0.5))
        rightLung.position = [0.05, 0.32, 0.01]

        // Stomach
        let stomach = makeEntity(name: "stomach", mesh: .generateSphere(radius: 0.035), color: UIColor.systemGreen.withAlphaComponent(0.5))
        stomach.position = [0.02, 0.2, 0.03]

        // Arms
        let leftUpperArm = makeEntity(name: "leftUpperArm", mesh: .generateCylinder(height: 0.14, radius: 0.025), color: neutralColor)
        leftUpperArm.position = [-0.15, 0.33, 0]
        leftUpperArm.orientation = simd_quatf(angle: 0.15, axis: [0, 0, 1])

        let rightUpperArm = makeEntity(name: "rightUpperArm", mesh: .generateCylinder(height: 0.14, radius: 0.025), color: neutralColor)
        rightUpperArm.position = [0.15, 0.33, 0]
        rightUpperArm.orientation = simd_quatf(angle: -0.15, axis: [0, 0, 1])

        let leftLowerArm = makeEntity(name: "leftLowerArm", mesh: .generateCylinder(height: 0.13, radius: 0.02), color: neutralColor)
        leftLowerArm.position = [-0.17, 0.18, 0]

        let rightLowerArm = makeEntity(name: "rightLowerArm", mesh: .generateCylinder(height: 0.13, radius: 0.02), color: neutralColor)
        rightLowerArm.position = [0.17, 0.18, 0]

        // Pelvis
        let pelvis = makeEntity(name: "pelvis", mesh: .generateBox(width: 0.18, height: 0.06, depth: 0.1, cornerRadius: 0.02), color: neutralColor)
        pelvis.position = [0, 0.1, 0]

        // Legs
        let leftUpperLeg = makeEntity(name: "leftUpperLeg", mesh: .generateCylinder(height: 0.18, radius: 0.03), color: neutralColor)
        leftUpperLeg.position = [-0.06, -0.02, 0]

        let rightUpperLeg = makeEntity(name: "rightUpperLeg", mesh: .generateCylinder(height: 0.18, radius: 0.03), color: neutralColor)
        rightUpperLeg.position = [0.06, -0.02, 0]

        let leftLowerLeg = makeEntity(name: "leftLowerLeg", mesh: .generateCylinder(height: 0.17, radius: 0.025), color: neutralColor)
        leftLowerLeg.position = [-0.06, -0.19, 0]

        let rightLowerLeg = makeEntity(name: "rightLowerLeg", mesh: .generateCylinder(height: 0.17, radius: 0.025), color: neutralColor)
        rightLowerLeg.position = [0.06, -0.19, 0]

        // Feet
        let leftFoot = makeEntity(name: "leftFoot", mesh: .generateBox(width: 0.04, height: 0.02, depth: 0.08, cornerRadius: 0.01), color: neutralColor)
        leftFoot.position = [-0.06, -0.29, 0.02]

        let rightFoot = makeEntity(name: "rightFoot", mesh: .generateBox(width: 0.04, height: 0.02, depth: 0.08, cornerRadius: 0.01), color: neutralColor)
        rightFoot.position = [0.06, -0.29, 0.02]

        // Add all to root
        let allEntities: [Entity] = [
            head, brain, neck, torso, heart, leftLung, rightLung, stomach,
            leftUpperArm, rightUpperArm, leftLowerArm, rightLowerArm,
            pelvis, leftUpperLeg, rightUpperLeg, leftLowerLeg, rightLowerLeg,
            leftFoot, rightFoot
        ]
        for entity in allEntities {
            root.addChild(entity)
        }

        // Add collision + input target to tappable parts
        let tappable = [head, torso, heart, leftLung, rightLung, stomach,
                        leftUpperArm, rightUpperArm, leftUpperLeg, rightUpperLeg]
        for entity in tappable {
            let bounds = entity.visualBounds(relativeTo: entity)
            entity.components.set(CollisionComponent(shapes: [.generateBox(size: bounds.extents * 1.2)]))
            entity.components.set(InputTargetComponent())
        }

        return BodyModel(
            root: root,
            head: head, brain: brain, torso: torso,
            heart: heart, leftLung: leftLung, rightLung: rightLung, stomach: stomach,
            leftUpperArm: leftUpperArm, rightUpperArm: rightUpperArm,
            leftLowerArm: leftLowerArm, rightLowerArm: rightLowerArm,
            leftUpperLeg: leftUpperLeg, rightUpperLeg: rightUpperLeg,
            leftLowerLeg: leftLowerLeg, rightLowerLeg: rightLowerLeg
        )
    }

    // MARK: - Health Data Mapping

    static func updateColors(body: BodyModel, metrics: [MetricCardData]) {
        let metricMap = Dictionary(uniqueKeysWithValues: metrics.map { ($0.type, $0) })

        // Heart
        if let hr = metricMap[.heartRate] {
            let color = healthColor(value: hr.currentValue, normalRange: 60...100)
            setColor(body.heart, color: color)
        }

        // Brain (HRV + Sleep)
        let hrv = metricMap[.heartRateVariability]
        let sleep = metricMap[.sleepDuration]
        if hrv != nil || sleep != nil {
            let hrvScore = hrv.map { healthScore(value: $0.currentValue, normalRange: 25...80) } ?? 0.5
            let sleepScore = sleep.map { healthScore(value: $0.currentValue, normalRange: 7...9) } ?? 0.5
            let avg = (hrvScore + sleepScore) / 2
            setColor(body.brain, color: scoreToColor(avg).withAlphaComponent(0.6))
        }

        // Lungs (SpO2 + Respiratory Rate)
        if let spo2 = metricMap[.oxygenSaturation] {
            let value = spo2.currentValue >= 1 ? spo2.currentValue : spo2.currentValue * 100
            let color = healthColor(value: value, normalRange: 95...100).withAlphaComponent(0.5)
            setColor(body.leftLung, color: color)
            setColor(body.rightLung, color: color)
        }

        // Stomach (Blood Glucose + BMI)
        if let glucose = metricMap[.bloodGlucose] {
            let color = healthColor(value: glucose.currentValue, normalRange: 70...100).withAlphaComponent(0.5)
            setColor(body.stomach, color: color)
        }

        // Head (general - based on HR + Sleep)
        if let hr = metricMap[.heartRate] {
            let score = healthScore(value: hr.currentValue, normalRange: 60...100)
            setColor(body.head, color: scoreToColor(score))
        }

        // Legs (Walking metrics)
        if let speed = metricMap[.walkingSpeed] {
            let color = healthColor(value: speed.currentValue, normalRange: 1.0...1.5)
            setColor(body.leftUpperLeg, color: color)
            setColor(body.rightUpperLeg, color: color)
            setColor(body.leftLowerLeg, color: color)
            setColor(body.rightLowerLeg, color: color)
        }

        // Arms (Activity)
        if let steps = metricMap[.stepCount] {
            let color = healthColor(value: steps.currentValue, normalRange: 7000...12000)
            setColor(body.leftUpperArm, color: color)
            setColor(body.rightUpperArm, color: color)
            setColor(body.leftLowerArm, color: color)
            setColor(body.rightLowerArm, color: color)
        }

        // Torso overall
        let overallScore = computeOverallScore(metrics)
        setColor(body.torso, color: scoreToColor(overallScore))
    }

    // MARK: - Heart Beat Animation

    static func animateHeartBeat(heart: ModelEntity, bpm: Double) {
        let duration = 60.0 / max(bpm, 40) // Duration of one beat
        let scaleUp = SIMD3<Float>(repeating: 1.3)
        let scaleDown = SIMD3<Float>(repeating: 1.0)

        // Simple toggle-based animation
        heart.move(to: Transform(scale: scaleUp, translation: heart.position), relativeTo: heart.parent, duration: duration * 0.2)

        DispatchQueue.main.asyncAfter(deadline: .now() + duration * 0.2) {
            heart.move(to: Transform(scale: scaleDown, translation: heart.position), relativeTo: heart.parent, duration: duration * 0.3)
        }
    }

    // MARK: - Part Info

    static func infoForPart(named name: String, metrics: [MetricCardData]) -> BodyPartInfo? {
        let metricMap = Dictionary(uniqueKeysWithValues: metrics.map { ($0.type, $0) })

        switch name {
        case "head", "brain":
            let relevantMetrics: [HealthMetricType] = [.heartRateVariability, .sleepDuration]
            let hrv = metricMap[.heartRateVariability]
            let sleep = metricMap[.sleepDuration]
            var details = "Brain & Cognitive Health\n"
            if let hrv = hrv { details += "HRV: \(hrv.formattedValue) ms\n" }
            if let sleep = sleep { details += "Sleep: \(sleep.formattedValue) hrs\n" }
            let status = determineStatus(metrics: [hrv, sleep].compactMap { $0 }, ranges: [25...80, 7...9])
            return BodyPartInfo(name: "Brain", metrics: relevantMetrics, status: status, details: details)

        case "heart":
            let relevantMetrics: [HealthMetricType] = [.heartRate, .restingHeartRate, .heartRateVariability]
            let hr = metricMap[.heartRate]
            let rhr = metricMap[.restingHeartRate]
            var details = "Heart Health\n"
            if let hr = hr { details += "Heart Rate: \(hr.formattedValue) bpm\n" }
            if let rhr = rhr { details += "Resting HR: \(rhr.formattedValue) bpm\n" }
            let status = determineStatus(metrics: [hr, rhr].compactMap { $0 }, ranges: [60...100, 50...80])
            return BodyPartInfo(name: "Heart", metrics: relevantMetrics, status: status, details: details)

        case "leftLung", "rightLung":
            let relevantMetrics: [HealthMetricType] = [.oxygenSaturation, .respiratoryRate]
            let spo2 = metricMap[.oxygenSaturation]
            let rr = metricMap[.respiratoryRate]
            var details = "Respiratory Health\n"
            if let spo2 = spo2 {
                let val = spo2.currentValue >= 1 ? spo2.currentValue : spo2.currentValue * 100
                details += "SpO2: \(String(format: "%.1f", val))%\n"
            }
            if let rr = rr { details += "Resp Rate: \(rr.formattedValue) br/min\n" }
            let status = determineStatus(metrics: [spo2, rr].compactMap { $0 }, ranges: [0.95...1.0, 12...20])
            return BodyPartInfo(name: "Lungs", metrics: relevantMetrics, status: status, details: details)

        case "stomach":
            let relevantMetrics: [HealthMetricType] = [.bloodGlucose, .bodyMassIndex]
            let glucose = metricMap[.bloodGlucose]
            let bmi = metricMap[.bodyMassIndex]
            var details = "Metabolic Health\n"
            if let glucose = glucose { details += "Blood Glucose: \(glucose.formattedValue) mg/dL\n" }
            if let bmi = bmi { details += "BMI: \(bmi.formattedValue)\n" }
            let status = determineStatus(metrics: [glucose, bmi].compactMap { $0 }, ranges: [70...100, 18.5...25])
            return BodyPartInfo(name: "Stomach", metrics: relevantMetrics, status: status, details: details)

        case "torso":
            var details = "Overall Body\n"
            let score = computeOverallScore(metrics)
            details += "Health Score: \(Int(score * 100))%"
            let status: BodyPartStatus = score >= 0.7 ? .healthy : score >= 0.4 ? .watch : .concern
            return BodyPartInfo(name: "Body", metrics: [.heartRate, .stepCount, .sleepDuration], status: status, details: details)

        case let name where name.contains("Leg") || name.contains("Foot"):
            let relevantMetrics: [HealthMetricType] = [.walkingSpeed, .walkingAsymmetryPercentage, .stepCount]
            let speed = metricMap[.walkingSpeed]
            let steps = metricMap[.stepCount]
            var details = "Mobility\n"
            if let speed = speed { details += "Walking Speed: \(speed.formattedValue) m/s\n" }
            if let steps = steps { details += "Steps: \(steps.formattedValue)\n" }
            let status = determineStatus(metrics: [speed, steps].compactMap { $0 }, ranges: [1.0...1.5, 7000...12000])
            return BodyPartInfo(name: "Legs", metrics: relevantMetrics, status: status, details: details)

        case let name where name.contains("Arm"):
            let relevantMetrics: [HealthMetricType] = [.activeEnergy, .exerciseMinutes]
            let energy = metricMap[.activeEnergy]
            let exercise = metricMap[.exerciseMinutes]
            var details = "Activity\n"
            if let energy = energy { details += "Active Energy: \(energy.formattedValue) kcal\n" }
            if let exercise = exercise { details += "Exercise: \(exercise.formattedValue) min\n" }
            let status = determineStatus(metrics: [energy, exercise].compactMap { $0 }, ranges: [200...600, 20...60])
            return BodyPartInfo(name: "Arms", metrics: relevantMetrics, status: status, details: details)

        default:
            return nil
        }
    }

    // MARK: - Private Helpers

    private static func makeEntity(name: String, mesh: MeshResource, color: UIColor) -> ModelEntity {
        let material = SimpleMaterial(color: color, isMetallic: false)
        let entity = ModelEntity(mesh: mesh, materials: [material])
        entity.name = name
        return entity
    }

    private static func setColor(_ entity: ModelEntity, color: UIColor) {
        entity.model?.materials = [SimpleMaterial(color: color, isMetallic: false)]
    }

    private static func healthColor(value: Double, normalRange: ClosedRange<Double>) -> UIColor {
        let score = healthScore(value: value, normalRange: normalRange)
        return scoreToColor(score)
    }

    private static func healthScore(value: Double, normalRange: ClosedRange<Double>) -> Double {
        if normalRange.contains(value) { return 1.0 }
        let mid = (normalRange.lowerBound + normalRange.upperBound) / 2
        let halfRange = (normalRange.upperBound - normalRange.lowerBound) / 2
        let distance = abs(value - mid) / halfRange
        return max(0, 1.0 - (distance - 1.0) * 0.5)
    }

    private static func scoreToColor(_ score: Double) -> UIColor {
        if score >= 0.8 { return UIColor.systemGreen }
        if score >= 0.5 { return UIColor.systemYellow }
        return UIColor.systemRed
    }

    private static func computeOverallScore(_ metrics: [MetricCardData]) -> Double {
        let checks: [(HealthMetricType, ClosedRange<Double>)] = [
            (.heartRate, 60...100), (.restingHeartRate, 50...80),
            (.oxygenSaturation, 0.95...1.0), (.stepCount, 7000...12000),
            (.sleepDuration, 7...9), (.bodyMassIndex, 18.5...25),
        ]
        var total = 0
        var good = 0
        for (type, range) in checks {
            if let m = metrics.first(where: { $0.type == type }) {
                total += 1
                if range.contains(m.currentValue) { good += 1 }
            }
        }
        return total > 0 ? Double(good) / Double(total) : 0.5
    }

    private static func determineStatus(metrics: [MetricCardData], ranges: [ClosedRange<Double>]) -> BodyPartStatus {
        guard !metrics.isEmpty else { return .healthy }
        var issues = 0
        for (i, metric) in metrics.enumerated() {
            if i < ranges.count && !ranges[i].contains(metric.currentValue) {
                issues += 1
            }
        }
        if issues == 0 { return .healthy }
        if issues == 1 { return .watch }
        return .concern
    }
}
