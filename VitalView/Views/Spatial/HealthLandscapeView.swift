import SwiftUI
import RealityKit
import Accelerate

struct HealthLandscapeView: View {
    @State private var viewModel = DashboardViewModel()
    @State private var terrainGenerated = false

    var body: some View {
        RealityView { content in
            // Register ECS systems
            registerSystems()

            let root = Entity()
            root.name = "HealthLandscape"
            root.position = SIMD3<Float>(0, 1.0, -2.0)
            content.add(root)
        } update: { content in
            guard !terrainGenerated,
                  !viewModel.metrics.isEmpty,
                  let root = content.entities.first(where: { $0.name == "HealthLandscape" })
            else { return }

            terrainGenerated = true

            // Generate terrain from health data
            if let glucoseMetric = viewModel.metrics.first(where: { $0.type == .bloodGlucose }) {
                let terrain = generateTerrainEntity(from: glucoseMetric, label: "Blood Glucose")
                terrain.position = SIMD3<Float>(0, 0, 0)
                root.addChild(terrain)
            }

            // Heart rate wave beside it
            if let hrMetric = viewModel.metrics.first(where: { $0.type == .heartRate }) {
                let wave = generateWaveEntity(from: hrMetric, label: "Heart Rate")
                wave.position = SIMD3<Float>(0.8, 0, 0)
                root.addChild(wave)
            }

            // Step count bars
            if let stepMetric = viewModel.metrics.first(where: { $0.type == .stepCount }) {
                let bars = generateBarEntity(from: stepMetric, label: "Steps")
                bars.position = SIMD3<Float>(-0.8, 0, 0)
                root.addChild(bars)
            }
        }
        .task {
            await viewModel.requestAuthorization()
        }
    }

    private func registerSystems() {
        TerrainAnimationSystem.registerSystem()
        AlertPulseSystem.registerSystem()
        HealthMetricComponent.registerComponent()
        TerrainVisualizationComponent.registerComponent()
        AlertPulseComponent.registerComponent()
    }

    // MARK: - Terrain from glucose data

    nonisolated private func generateTerrainEntity(from metric: MetricCardData, label: String) -> Entity {
        let entity = Entity()
        entity.name = label

        let data = metric.trendValues.isEmpty
            ? (0..<49).map { _ in Double.random(in: 80...140) }
            : metric.trendValues

        // Pad to square grid
        let gridSize = Int(ceil(sqrt(Double(data.count))))
        var paddedData = data.map { Float($0) }
        while paddedData.count < gridSize * gridSize {
            paddedData.append(paddedData.last ?? 100)
        }

        // Normalize
        let normalized = SIMDHealthTimeSeries(
            timestamps: paddedData.map { Double($0) },
            values: paddedData
        ).normalizedValues()

        // Generate vertices
        let vertices = SIMDMeshGenerator.generateTerrainVertices(
            data: normalized,
            width: 0.6,
            depth: 0.6,
            heightScale: 0.15
        )

        // Generate colors based on glucose thresholds
        let colors = SIMDMeshGenerator.generateVertexColors(
            data: paddedData,
            lowThreshold: 70,
            highThreshold: 140
        )

        // Build mesh
        if let meshEntity = buildTerrainMesh(vertices: vertices, colors: colors, gridSize: gridSize) {
            entity.addChild(meshEntity)
        }

        entity.components.set(TerrainVisualizationComponent(
            heightScale: 0.15,
            targetHeightScale: 0.15
        ))
        entity.components.set(HealthMetricComponent(metricType: "bloodGlucose"))

        return entity
    }

    // MARK: - Heart rate wave

    nonisolated private func generateWaveEntity(from metric: MetricCardData, label: String) -> Entity {
        let entity = Entity()
        entity.name = label

        let values = metric.trendValues.isEmpty
            ? (0..<7).map { _ in Double.random(in: 60...100) }
            : metric.trendValues

        // Create a series of spheres representing the wave
        let count = values.count
        let spacing: Float = 0.08
        let startX = -Float(count - 1) / 2 * spacing

        for (i, value) in values.enumerated() {
            let normalized = Float((value - 40) / 80) // Normalize HR 40-120 range
            let sphere = ModelEntity(
                mesh: .generateSphere(radius: 0.015),
                materials: [SimpleMaterial(color: heartRateColor(bpm: value), isMetallic: false)]
            )
            sphere.position = SIMD3<Float>(
                startX + Float(i) * spacing,
                normalized * 0.1,
                0
            )
            entity.addChild(sphere)

            // Connect with cylinders
            if i > 0 {
                let prevNorm = Float((values[i-1] - 40) / 80)
                let prevPos = SIMD3<Float>(startX + Float(i-1) * spacing, prevNorm * 0.1, 0)
                let currPos = sphere.position
                if let connector = createConnector(from: prevPos, to: currPos, color: heartRateColor(bpm: value)) {
                    entity.addChild(connector)
                }
            }
        }

        entity.components.set(HealthMetricComponent(metricType: "heartRate"))
        return entity
    }

    // MARK: - Step count bars

    nonisolated private func generateBarEntity(from metric: MetricCardData, label: String) -> Entity {
        let entity = Entity()
        entity.name = label

        let values = metric.trendValues.isEmpty
            ? (0..<7).map { _ in Double.random(in: 3000...12000) }
            : metric.trendValues

        let maxVal = values.max() ?? 1
        let spacing: Float = 0.06
        let startX = -Float(values.count - 1) / 2 * spacing

        for (i, value) in values.enumerated() {
            let height = Float(value / maxVal) * 0.2
            let bar = ModelEntity(
                mesh: .generateBox(width: 0.03, height: max(height, 0.005), depth: 0.03, cornerRadius: 0.003),
                materials: [SimpleMaterial(color: .systemTeal, isMetallic: false)]
            )
            bar.position = SIMD3<Float>(startX + Float(i) * spacing, height / 2, 0)
            entity.addChild(bar)
        }

        entity.components.set(HealthMetricComponent(metricType: "stepCount"))
        return entity
    }

    // MARK: - Helpers

    nonisolated private func buildTerrainMesh(vertices: [SIMD3<Float>], colors: [SIMD4<Float>], gridSize: Int) -> ModelEntity? {
        guard gridSize > 1 else { return nil }

        var descriptor = MeshDescriptor(name: "HealthTerrain")
        descriptor.positions = MeshBuffer(vertices)

        // Generate triangle indices for grid
        var indices: [UInt32] = []
        for row in 0..<(gridSize - 1) {
            for col in 0..<(gridSize - 1) {
                let topLeft = UInt32(row * gridSize + col)
                let topRight = topLeft + 1
                let bottomLeft = UInt32((row + 1) * gridSize + col)
                let bottomRight = bottomLeft + 1

                indices.append(contentsOf: [topLeft, bottomLeft, topRight])
                indices.append(contentsOf: [topRight, bottomLeft, bottomRight])
            }
        }
        descriptor.primitives = .triangles(indices)

        // Compute normals
        var normals = [SIMD3<Float>](repeating: SIMD3<Float>(0, 1, 0), count: vertices.count)
        for i in stride(from: 0, to: indices.count, by: 3) {
            let i0 = Int(indices[i])
            let i1 = Int(indices[i + 1])
            let i2 = Int(indices[i + 2])
            let v0 = vertices[i0]
            let v1 = vertices[i1]
            let v2 = vertices[i2]
            let normal = normalize(cross(v1 - v0, v2 - v0))
            normals[i0] += normal
            normals[i1] += normal
            normals[i2] += normal
        }
        normals = normals.map { normalize($0) }
        descriptor.normals = MeshBuffer(normals)

        do {
            let mesh = try MeshResource.generate(from: [descriptor])
            var material = SimpleMaterial()
            material.color = .init(tint: .systemGreen.withAlphaComponent(0.8))
            material.roughness = 0.6
            return ModelEntity(mesh: mesh, materials: [material])
        } catch {
            return nil
        }
    }

    nonisolated private func createConnector(from start: SIMD3<Float>, to end: SIMD3<Float>, color: UIColor) -> ModelEntity? {
        let diff = end - start
        let distance = length(diff)
        guard distance > 0.001 else { return nil }

        let midpoint = (start + end) / 2
        let entity = ModelEntity(
            mesh: .generateCylinder(height: distance, radius: 0.003),
            materials: [SimpleMaterial(color: color, isMetallic: false)]
        )

        // Orient cylinder along the line
        let direction = normalize(diff)
        let up = SIMD3<Float>(0, 1, 0)
        let rotAxis = cross(up, direction)
        let rotAngle = acos(min(max(dot(up, direction), -1), 1))
        if length(rotAxis) > 0.001 {
            entity.orientation = simd_quatf(angle: rotAngle, axis: normalize(rotAxis))
        }
        entity.position = midpoint

        return entity
    }

    nonisolated private func heartRateColor(bpm: Double) -> UIColor {
        if bpm > 100 { return .systemRed }
        if bpm > 85 { return .systemOrange }
        if bpm < 50 { return .systemBlue }
        return .systemGreen
    }
}
