import HealthKit
import Accelerate
import simd

struct SIMDHealthTimeSeries: Sendable {
    var timestamps: [Double]
    var values: [Float]
    var count: Int

    var minValue: Float
    var maxValue: Float
    var meanValue: Float
    var stdDev: Float

    init(samples: [HKQuantitySample], unit: HKUnit) {
        self.count = samples.count

        guard count > 0 else {
            self.timestamps = []
            self.values = []
            self.minValue = 0
            self.maxValue = 0
            self.meanValue = 0
            self.stdDev = 0
            return
        }

        self.timestamps = [Double](repeating: 0, count: count)
        self.values = [Float](repeating: 0, count: count)

        let referenceDate = samples[0].startDate.timeIntervalSinceReferenceDate

        for i in 0..<count {
            timestamps[i] = samples[i].startDate.timeIntervalSinceReferenceDate - referenceDate
            values[i] = Float(samples[i].quantity.doubleValue(for: unit))
        }

        // Vectorized statistics via Accelerate
        var min: Float = 0, max: Float = 0, mean: Float = 0
        vDSP_minv(values, 1, &min, vDSP_Length(count))
        vDSP_maxv(values, 1, &max, vDSP_Length(count))
        vDSP_meanv(values, 1, &mean, vDSP_Length(count))

        self.minValue = min
        self.maxValue = max
        self.meanValue = mean

        var measq: Float = 0
        vDSP_measqv(values, 1, &measq, vDSP_Length(count))
        self.stdDev = sqrt(Swift.max(0, measq - mean * mean))
    }

    // Initialize from raw float arrays (for testing / mock data)
    init(timestamps: [Double], values: [Float]) {
        self.count = values.count
        self.timestamps = timestamps
        self.values = values

        guard count > 0 else {
            self.minValue = 0
            self.maxValue = 0
            self.meanValue = 0
            self.stdDev = 0
            return
        }

        var min: Float = 0, max: Float = 0, mean: Float = 0
        vDSP_minv(values, 1, &min, vDSP_Length(count))
        vDSP_maxv(values, 1, &max, vDSP_Length(count))
        vDSP_meanv(values, 1, &mean, vDSP_Length(count))

        self.minValue = min
        self.maxValue = max
        self.meanValue = mean

        var measq: Float = 0
        vDSP_measqv(values, 1, &measq, vDSP_Length(count))
        self.stdDev = sqrt(Swift.max(0, measq - mean * mean))
    }

    // MARK: - Vectorized Normalization (maps to 0...1)

    func normalizedValues() -> [Float] {
        guard count > 0, maxValue > minValue else {
            return [Float](repeating: 0.5, count: count)
        }

        var result = values
        let range = maxValue - minValue

        var negMin = -minValue
        vDSP_vsadd(result, 1, &negMin, &result, 1, vDSP_Length(count))
        var invRange = 1.0 / range
        vDSP_vsmul(result, 1, &invRange, &result, 1, vDSP_Length(count))

        return result
    }

    // MARK: - Downsample (max-pooling)

    func downsample(to targetCount: Int) -> [Float] {
        guard count > targetCount, targetCount > 0 else { return values }

        let chunkSize = count / targetCount
        var result = [Float](repeating: 0, count: targetCount)

        for i in 0..<targetCount {
            let start = i * chunkSize
            let len = Swift.min(chunkSize, count - start)
            var maxVal: Float = 0
            values.withUnsafeBufferPointer { buffer in
                vDSP_maxv(buffer.baseAddress! + start, 1, &maxVal, vDSP_Length(len))
            }
            result[i] = maxVal
        }

        return result
    }
}
