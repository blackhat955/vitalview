import simd

enum SIMDMeshGenerator {

    static func generateTerrainVertices(
        data: [Float],
        width: Float,
        depth: Float,
        heightScale: Float
    ) -> [SIMD3<Float>] {

        let count = data.count
        guard count > 0 else { return [] }

        let gridSize = max(1, Int(sqrt(Float(count))))
        var vertices = [SIMD3<Float>](repeating: .zero, count: count)

        let xStep = width / Float(gridSize)
        let zStep = depth / Float(gridSize)

        // Process 4 vertices at a time using SIMD4
        let simdCount = count / 4

        for batch in 0..<simdCount {
            let baseIdx = batch * 4

            let heights = SIMD4<Float>(
                data[baseIdx], data[baseIdx + 1],
                data[baseIdx + 2], data[baseIdx + 3]
            ) * heightScale

            for j in 0..<4 {
                let idx = baseIdx + j
                let row = idx / gridSize
                let col = idx % gridSize
                vertices[idx] = SIMD3<Float>(
                    Float(col) * xStep - width / 2,
                    heights[j],
                    Float(row) * zStep - depth / 2
                )
            }
        }

        // Remainder
        for i in (simdCount * 4)..<count {
            let row = i / gridSize
            let col = i % gridSize
            vertices[i] = SIMD3<Float>(
                Float(col) * xStep - width / 2,
                data[i] * heightScale,
                Float(row) * zStep - depth / 2
            )
        }

        return vertices
    }

    static func generateVertexColors(
        data: [Float],
        lowThreshold: Float,
        highThreshold: Float,
        normalColor: SIMD4<Float> = SIMD4(0.2, 0.8, 0.4, 1.0),
        warningColor: SIMD4<Float> = SIMD4(1.0, 0.8, 0.0, 1.0),
        criticalColor: SIMD4<Float> = SIMD4(1.0, 0.2, 0.2, 1.0)
    ) -> [SIMD4<Float>] {

        data.map { value in
            if value < lowThreshold {
                let t = lowThreshold > 0 ? max(0, value / lowThreshold) : Float(0)
                return mix(criticalColor, normalColor, t: SIMD4(repeating: t))
            } else if value > highThreshold {
                let t = min(1, (value - highThreshold) / max(highThreshold * 0.5, 0.001))
                return mix(warningColor, criticalColor, t: SIMD4(repeating: t))
            }
            return normalColor
        }
    }
}
