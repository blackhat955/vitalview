import XCTest
import Accelerate
@testable import VitalView

// MARK: - SIMD Pipeline Tests

final class SIMDHealthTimeSeriesTests: XCTestCase {

    func testEmptySeriesHasZeroStats() {
        let series = SIMDHealthTimeSeries(timestamps: [], values: [])
        XCTAssertEqual(series.count, 0)
        XCTAssertEqual(series.minValue, 0)
        XCTAssertEqual(series.maxValue, 0)
        XCTAssertEqual(series.meanValue, 0)
        XCTAssertEqual(series.stdDev, 0)
    }

    func testStatisticsMatchScalar() {
        let values: [Float] = [72, 85, 60, 95, 78, 88, 65, 92, 70, 80]
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        XCTAssertEqual(series.count, 10)

        // Scalar verification
        let scalarMin = values.min()!
        let scalarMax = values.max()!
        let scalarMean = values.reduce(0, +) / Float(values.count)

        XCTAssertEqual(series.minValue, scalarMin, accuracy: 0.001)
        XCTAssertEqual(series.maxValue, scalarMax, accuracy: 0.001)
        XCTAssertEqual(series.meanValue, scalarMean, accuracy: 0.001)

        // StdDev verification
        let variance = values.map { ($0 - scalarMean) * ($0 - scalarMean) }.reduce(0, +) / Float(values.count)
        let scalarStdDev = sqrt(variance)
        XCTAssertEqual(series.stdDev, scalarStdDev, accuracy: 0.01)
    }

    func testNormalizationMapsTo01() {
        let values: [Float] = [10, 20, 30, 40, 50]
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        let normalized = series.normalizedValues()

        XCTAssertEqual(normalized.count, 5)
        XCTAssertEqual(normalized[0], 0.0, accuracy: 0.001)
        XCTAssertEqual(normalized[4], 1.0, accuracy: 0.001)
        XCTAssertEqual(normalized[2], 0.5, accuracy: 0.001)
    }

    func testNormalizationWithEqualValues() {
        let values: [Float] = [75, 75, 75]
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        let normalized = series.normalizedValues()
        // When all values equal, should return 0.5
        for v in normalized {
            XCTAssertEqual(v, 0.5, accuracy: 0.001)
        }
    }

    func testDownsampleReducesCount() {
        let values = (0..<100).map { Float($0) }
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        let downsampled = series.downsample(to: 10)
        XCTAssertEqual(downsampled.count, 10)

        // Max-pooling: each chunk of 10 should return max
        // Chunk 0: [0..9] → max = 9
        XCTAssertEqual(downsampled[0], 9.0, accuracy: 0.001)
        // Chunk 9: [90..99] → max = 99
        XCTAssertEqual(downsampled[9], 99.0, accuracy: 0.001)
    }

    func testDownsampleReturnsOriginalIfSmaller() {
        let values: [Float] = [1, 2, 3]
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        let downsampled = series.downsample(to: 10)
        XCTAssertEqual(downsampled, values)
    }
}

// MARK: - Mesh Generator Tests

final class SIMDMeshGeneratorTests: XCTestCase {

    func testTerrainVertexCount() {
        let data: [Float] = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9]
        let vertices = SIMDMeshGenerator.generateTerrainVertices(
            data: data, width: 1.0, depth: 1.0, heightScale: 0.5
        )
        XCTAssertEqual(vertices.count, data.count)
    }

    func testTerrainVertexHeightScaling() {
        let data: [Float] = [0.0, 0.5, 1.0, 0.0]
        let heightScale: Float = 2.0
        let vertices = SIMDMeshGenerator.generateTerrainVertices(
            data: data, width: 1.0, depth: 1.0, heightScale: heightScale
        )

        // Value of 0.5 * heightScale = 1.0
        XCTAssertEqual(vertices[1].y, 1.0, accuracy: 0.001)
        // Value of 1.0 * heightScale = 2.0
        XCTAssertEqual(vertices[2].y, 2.0, accuracy: 0.001)
    }

    func testEmptyDataReturnsNoVertices() {
        let vertices = SIMDMeshGenerator.generateTerrainVertices(
            data: [], width: 1.0, depth: 1.0, heightScale: 1.0
        )
        XCTAssertTrue(vertices.isEmpty)
    }

    func testVertexColorsBelowThreshold() {
        let data: [Float] = [50, 50, 50]  // All below low threshold
        let colors = SIMDMeshGenerator.generateVertexColors(
            data: data, lowThreshold: 70, highThreshold: 140
        )
        XCTAssertEqual(colors.count, 3)
        // Colors should differ from the normal green (0.2, 0.8, 0.4, 1.0)
        // They'll be interpolated between critical and normal
        for color in colors {
            XCTAssertNotEqual(color.y, 0.8, "Green channel should differ from normal for low values")
        }
    }

    func testVertexColorsAboveThreshold() {
        let data: [Float] = [200, 200, 200]  // All above high threshold
        let colors = SIMDMeshGenerator.generateVertexColors(
            data: data, lowThreshold: 70, highThreshold: 140
        )
        XCTAssertEqual(colors.count, 3)
        // Should lean toward critical (red)
        for color in colors {
            XCTAssertGreaterThan(color.x, 0.5, "Red channel should be prominent for high values")
        }
    }

    func testVertexColorsNormalRange() {
        let data: [Float] = [100, 110, 120]  // Within normal range
        let colors = SIMDMeshGenerator.generateVertexColors(
            data: data, lowThreshold: 70, highThreshold: 140
        )
        // Should be green (normal)
        for color in colors {
            XCTAssertGreaterThan(color.y, 0.5, "Green channel should be prominent for normal values")
        }
    }
}

// MARK: - Correlation Engine Tests

final class CorrelationEngineTests: XCTestCase {

    func testPerfectPositiveCorrelation() {
        let engine = CorrelationEngine()
        let x: [Float] = [1, 2, 3, 4, 5]
        let y: [Float] = [2, 4, 6, 8, 10]
        let corr = engine.pearsonCorrelation(x, y)
        XCTAssertEqual(corr, 1.0, accuracy: 0.001)
    }

    func testPerfectNegativeCorrelation() {
        let engine = CorrelationEngine()
        let x: [Float] = [1, 2, 3, 4, 5]
        let y: [Float] = [10, 8, 6, 4, 2]
        let corr = engine.pearsonCorrelation(x, y)
        XCTAssertEqual(corr, -1.0, accuracy: 0.001)
    }

    func testNoCorrelation() {
        let engine = CorrelationEngine()
        let x: [Float] = [1, 2, 3, 4, 5]
        let y: [Float] = [5, 5, 5, 5, 5]  // Constant — no correlation
        let corr = engine.pearsonCorrelation(x, y)
        XCTAssertEqual(corr, 0.0, accuracy: 0.001)
    }

    func testTooFewSamplesReturnsZero() {
        let engine = CorrelationEngine()
        let x: [Float] = [1, 2]
        let y: [Float] = [3, 4]
        let corr = engine.pearsonCorrelation(x, y)
        XCTAssertEqual(corr, 0.0)
    }
}

// MARK: - Anomaly Detector Tests

final class AnomalyDetectorTests: XCTestCase {

    func testDetectsHighAnomaly() {
        // Mean ~75, stddev ~5. Value of 100 is 5 std devs away
        var values: [Float] = Array(repeating: 75, count: 50)
        values.append(100)  // Outlier
        let timestamps = values.indices.map { Double($0) }
        let dates = values.indices.map { Date(timeIntervalSinceNow: Double($0) * -86400) }

        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)
        let detector = AnomalyDetector()
        let anomalies = detector.detectAnomalies(in: series, metricType: .heartRate, dates: dates)

        XCTAssertFalse(anomalies.isEmpty, "Should detect the outlier")
        if let first = anomalies.first {
            XCTAssertEqual(Double(first.value), 100, accuracy: 0.1)
        }
    }

    func testNoAnomaliesInUniformData() {
        let values: [Float] = (0..<30).map { _ in Float.random(in: 74...76) }
        let timestamps = values.indices.map { Double($0) }
        let dates = values.indices.map { Date(timeIntervalSinceNow: Double($0) * -86400) }

        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)
        let detector = AnomalyDetector()
        let anomalies = detector.detectAnomalies(in: series, metricType: .heartRate, dates: dates)

        XCTAssertTrue(anomalies.isEmpty, "Uniform data should have no anomalies")
    }

    func testTrendShiftDetection() {
        // First 7 days low, next 7 days high
        var values: [Float] = Array(repeating: 70, count: 7)
        values.append(contentsOf: Array(repeating: 90, count: 7))

        let detector = AnomalyDetector()
        let trend = detector.detectTrendShifts(values: values, windowSize: 7)

        XCTAssertEqual(trend.direction, .increasing)
        XCTAssertGreaterThan(trend.changePercent, 5)
    }

    func testStableTrend() {
        let values: [Float] = Array(repeating: 75, count: 14)
        let detector = AnomalyDetector()
        let trend = detector.detectTrendShifts(values: values, windowSize: 7)

        XCTAssertEqual(trend.direction, .stable)
    }
}

// MARK: - HealthMetricType Tests

final class HealthMetricTypeTests: XCTestCase {

    func testAllCasesHaveDisplayNames() {
        for metric in HealthMetricType.allCases {
            XCTAssertFalse(metric.displayName.isEmpty, "\(metric.rawValue) missing displayName")
        }
    }

    func testAllCasesHaveIcons() {
        for metric in HealthMetricType.allCases {
            XCTAssertFalse(metric.iconName.isEmpty, "\(metric.rawValue) missing icon")
        }
    }

    func testAllCasesHaveUnitLabels() {
        for metric in HealthMetricType.allCases {
            XCTAssertFalse(metric.unitLabel.isEmpty, "\(metric.rawValue) missing unitLabel")
        }
    }

    func testCumulativeMetricsIdentified() {
        XCTAssertTrue(HealthMetricType.stepCount.isCumulative)
        XCTAssertTrue(HealthMetricType.activeEnergy.isCumulative)
        XCTAssertFalse(HealthMetricType.heartRate.isCumulative)
        XCTAssertFalse(HealthMetricType.bloodGlucose.isCumulative)
    }
}

// MARK: - Performance Tests

final class SIMDPerformanceTests: XCTestCase {

    func testNormalizationPerformance() {
        let values = (0..<10000).map { _ in Float.random(in: 0...200) }
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        measure {
            _ = series.normalizedValues()
        }
    }

    func testDownsamplePerformance() {
        let values = (0..<100000).map { _ in Float.random(in: 0...200) }
        let timestamps = values.indices.map { Double($0) }
        let series = SIMDHealthTimeSeries(timestamps: timestamps, values: values)

        measure {
            _ = series.downsample(to: 1024)
        }
    }

    func testTerrainGenerationPerformance() {
        let data = (0..<1024).map { _ in Float.random(in: 0...1) }

        measure {
            _ = SIMDMeshGenerator.generateTerrainVertices(
                data: data, width: 1.0, depth: 1.0, heightScale: 0.3
            )
        }
    }

    func testCorrelationPerformance() {
        let x = (0..<10000).map { _ in Float.random(in: 0...100) }
        let y = (0..<10000).map { _ in Float.random(in: 0...100) }
        let engine = CorrelationEngine()

        measure {
            _ = engine.pearsonCorrelation(x, y)
        }
    }
}
