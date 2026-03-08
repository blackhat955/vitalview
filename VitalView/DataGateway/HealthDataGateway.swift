import HealthKit

actor HealthDataGateway {

    nonisolated let healthStore = HKHealthStore()

    static let readTypes: Set<HKObjectType> = {
        var types: Set<HKObjectType> = [
            // Heart
            HKQuantityType(.heartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.walkingHeartRateAverage),
            HKQuantityType(.bloodPressureSystolic),
            HKQuantityType(.bloodPressureDiastolic),
            // Activity
            HKQuantityType(.stepCount),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.appleExerciseTime),
            HKQuantityType(.appleStandTime),
            HKQuantityType(.distanceWalkingRunning),
            HKQuantityType(.flightsClimbed),
            // Metabolic
            HKQuantityType(.bloodGlucose),
            HKQuantityType(.bodyMass),
            HKQuantityType(.bodyMassIndex),
            HKQuantityType(.bodyFatPercentage),
            HKQuantityType(.leanBodyMass),
            HKQuantityType(.dietaryCarbohydrates),
            HKQuantityType(.dietarySugar),
            HKQuantityType(.dietaryFiber),
            HKQuantityType(.dietaryProtein),
            HKQuantityType(.dietaryFatTotal),
            HKQuantityType(.dietaryWater),
            // Respiratory
            HKQuantityType(.oxygenSaturation),
            HKQuantityType(.respiratoryRate),
            HKQuantityType(.peakExpiratoryFlowRate),
            HKQuantityType(.forcedVitalCapacity),
            // Sleep
            HKCategoryType(.sleepAnalysis),
            // Vitals
            HKQuantityType(.bodyTemperature),
            HKQuantityType(.bloodAlcoholContent),
            HKQuantityType(.electrodermalActivity),
            // Hearing
            HKQuantityType(.environmentalAudioExposure),
            HKQuantityType(.headphoneAudioExposure),
            // Mobility
            HKQuantityType(.walkingSpeed),
            HKQuantityType(.walkingStepLength),
            HKQuantityType(.walkingDoubleSupportPercentage),
            HKQuantityType(.walkingAsymmetryPercentage),
            HKQuantityType(.sixMinuteWalkTestDistance),
            HKQuantityType(.stairAscentSpeed),
            HKQuantityType(.stairDescentSpeed),
            // Symptoms
            HKQuantityType(.numberOfTimesFallen),
            // Cycle Tracking
            HKQuantityType(.basalBodyTemperature),
            // Other
            HKQuantityType(.uvExposure),
        ]
        return types
    }()

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthDataError.unavailable
        }
        try await healthStore.requestAuthorization(
            toShare: [],
            read: Self.readTypes
        )
    }

    // MARK: - Time Series Query (returns raw samples as SIMD-friendly container)

    func queryTimeSeries(
        type: HKQuantityType,
        unit: HKUnit,
        from startDate: Date,
        to endDate: Date
    ) async throws -> SIMDHealthTimeSeries {

        let predicate = HKQuery.predicateForSamples(
            withStart: startDate, end: endDate, options: .strictStartDate
        )

        let samples: [HKQuantitySample] = try await withCheckedThrowingContinuation { cont in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
            ) { _, results, error in
                if let error { cont.resume(throwing: error); return }
                cont.resume(returning: (results as? [HKQuantitySample]) ?? [])
            }
            healthStore.execute(query)
        }

        return SIMDHealthTimeSeries(samples: samples, unit: unit)
    }

    // MARK: - Statistics Collection Query (aggregated)

    func queryStatistics(
        type: HKQuantityType,
        unit: HKUnit,
        from startDate: Date,
        to endDate: Date,
        interval: DateComponents
    ) async throws -> [StatisticsPoint] {

        let predicate = HKQuery.predicateForSamples(
            withStart: startDate, end: endDate
        )

        let query = HKStatisticsCollectionQuery(
            quantityType: type,
            quantitySamplePredicate: predicate,
            options: [.discreteAverage, .discreteMin, .discreteMax],
            anchorDate: startDate,
            intervalComponents: interval
        )

        return try await withCheckedThrowingContinuation { cont in
            query.initialResultsHandler = { _, collection, error in
                if let error { cont.resume(throwing: error); return }
                guard let collection else {
                    cont.resume(returning: []); return
                }
                var points: [StatisticsPoint] = []
                collection.enumerateStatistics(from: startDate, to: endDate) { stats, _ in
                    if let avg = stats.averageQuantity()?.doubleValue(for: unit) {
                        points.append(StatisticsPoint(
                            date: stats.startDate,
                            average: Float(avg),
                            min: Float(stats.minimumQuantity()?.doubleValue(for: unit) ?? avg),
                            max: Float(stats.maximumQuantity()?.doubleValue(for: unit) ?? avg)
                        ))
                    }
                }
                cont.resume(returning: points)
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Cumulative Statistics (for step count, calories, etc.)

    func queryCumulativeStatistics(
        type: HKQuantityType,
        unit: HKUnit,
        from startDate: Date,
        to endDate: Date,
        interval: DateComponents
    ) async throws -> [StatisticsPoint] {

        let predicate = HKQuery.predicateForSamples(
            withStart: startDate, end: endDate
        )

        let query = HKStatisticsCollectionQuery(
            quantityType: type,
            quantitySamplePredicate: predicate,
            options: [.cumulativeSum],
            anchorDate: startDate,
            intervalComponents: interval
        )

        return try await withCheckedThrowingContinuation { cont in
            query.initialResultsHandler = { _, collection, error in
                if let error { cont.resume(throwing: error); return }
                guard let collection else {
                    cont.resume(returning: []); return
                }
                var points: [StatisticsPoint] = []
                collection.enumerateStatistics(from: startDate, to: endDate) { stats, _ in
                    if let sum = stats.sumQuantity()?.doubleValue(for: unit) {
                        let val = Float(sum)
                        points.append(StatisticsPoint(
                            date: stats.startDate,
                            average: val,
                            min: val,
                            max: val
                        ))
                    }
                }
                cont.resume(returning: points)
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Background Observer

    nonisolated func observeChanges(for type: HKSampleType, handler: @escaping @Sendable () -> Void) {
        let query = HKObserverQuery(sampleType: type, predicate: nil) { _, completionHandler, _ in
            handler()
            completionHandler()
        }
        healthStore.execute(query)
    }
}

// MARK: - Supporting Types

struct StatisticsPoint: Sendable {
    let date: Date
    let average: Float
    let min: Float
    let max: Float
}

enum HealthDataError: Error, LocalizedError {
    case unavailable
    case authorizationDenied
    case queryFailed(String)

    var errorDescription: String? {
        switch self {
        case .unavailable: "HealthKit is not available on this device."
        case .authorizationDenied: "HealthKit authorization was denied."
        case .queryFailed(let msg): "HealthKit query failed: \(msg)"
        }
    }
}
