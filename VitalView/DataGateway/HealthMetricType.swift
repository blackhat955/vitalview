import HealthKit

enum HealthMetricCategory: String, CaseIterable, Identifiable, Sendable {
    case heart = "Heart"
    case activity = "Activity"
    case metabolic = "Metabolic"
    case respiratory = "Respiratory"
    case sleep = "Sleep"
    case vitals = "Vitals"
    case hearing = "Hearing"
    case mobility = "Mobility"
    case symptoms = "Symptoms"
    case cycleTracking = "Cycle Tracking"
    case otherData = "Other Data"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .heart: "heart.fill"
        case .activity: "figure.run"
        case .metabolic: "drop.fill"
        case .respiratory: "lungs.fill"
        case .sleep: "bed.double.fill"
        case .vitals: "waveform.path.ecg.rectangle"
        case .hearing: "ear.fill"
        case .mobility: "figure.walk.motion"
        case .symptoms: "list.clipboard.fill"
        case .cycleTracking: "calendar.circle.fill"
        case .otherData: "chart.bar.fill"
        }
    }
}

enum HealthMetricType: String, CaseIterable, Identifiable, Sendable {
    // Heart
    case heartRate
    case heartRateVariability
    case restingHeartRate
    case walkingHeartRateAverage
    case bloodPressureSystolic
    case bloodPressureDiastolic

    // Activity
    case stepCount
    case activeEnergy
    case exerciseMinutes
    case standHours
    case distanceWalkingRunning
    case flightsClimbed
    case appleStandTime

    // Metabolic
    case bloodGlucose
    case bodyMass
    case bodyMassIndex
    case bodyFatPercentage
    case leanBodyMass
    case dietaryCarbohydrates
    case dietarySugar
    case dietaryFiber
    case dietaryProtein
    case dietaryFatTotal

    // Respiratory
    case oxygenSaturation
    case respiratoryRate
    case peakExpiratoryFlowRate
    case forcedVitalCapacity

    // Sleep
    case sleepDuration
    case sleepHeartRate

    // Vitals
    case bodyTemperature
    case bloodAlcoholContent
    case electrodermalActivity

    // Hearing
    case environmentalAudioExposure
    case headphoneAudioExposure

    // Mobility
    case walkingSpeed
    case walkingStepLength
    case walkingDoubleSupportPercentage
    case walkingAsymmetryPercentage
    case sixMinuteWalkTestDistance
    case stairAscentSpeed
    case stairDescentSpeed

    // Symptoms
    case numberOfTimesFallen

    // Cycle Tracking
    case basalBodyTemperature

    // Other
    case waterIntake
    case mindfulMinutes
    case handwashingDuration
    case uvExposure

    var id: String { rawValue }

    var category: HealthMetricCategory {
        switch self {
        case .heartRate, .heartRateVariability, .restingHeartRate,
             .walkingHeartRateAverage, .bloodPressureSystolic, .bloodPressureDiastolic:
            .heart
        case .stepCount, .activeEnergy, .exerciseMinutes, .standHours,
             .distanceWalkingRunning, .flightsClimbed, .appleStandTime:
            .activity
        case .bloodGlucose, .bodyMass, .bodyMassIndex, .bodyFatPercentage,
             .leanBodyMass, .dietaryCarbohydrates, .dietarySugar,
             .dietaryFiber, .dietaryProtein, .dietaryFatTotal:
            .metabolic
        case .oxygenSaturation, .respiratoryRate, .peakExpiratoryFlowRate,
             .forcedVitalCapacity:
            .respiratory
        case .sleepDuration, .sleepHeartRate:
            .sleep
        case .bodyTemperature, .bloodAlcoholContent, .electrodermalActivity:
            .vitals
        case .environmentalAudioExposure, .headphoneAudioExposure:
            .hearing
        case .walkingSpeed, .walkingStepLength, .walkingDoubleSupportPercentage,
             .walkingAsymmetryPercentage, .sixMinuteWalkTestDistance,
             .stairAscentSpeed, .stairDescentSpeed:
            .mobility
        case .numberOfTimesFallen:
            .symptoms
        case .basalBodyTemperature:
            .cycleTracking
        case .waterIntake, .mindfulMinutes, .handwashingDuration, .uvExposure:
            .otherData
        }
    }

    var displayName: String {
        switch self {
        case .heartRate: "Heart Rate"
        case .heartRateVariability: "HRV"
        case .restingHeartRate: "Resting HR"
        case .walkingHeartRateAverage: "Walking HR Avg"
        case .bloodPressureSystolic: "BP Systolic"
        case .bloodPressureDiastolic: "BP Diastolic"
        case .stepCount: "Steps"
        case .activeEnergy: "Active Energy"
        case .exerciseMinutes: "Exercise Minutes"
        case .standHours: "Stand Hours"
        case .distanceWalkingRunning: "Distance"
        case .flightsClimbed: "Flights Climbed"
        case .appleStandTime: "Stand Time"
        case .bloodGlucose: "Blood Glucose"
        case .bodyMass: "Body Mass"
        case .bodyMassIndex: "BMI"
        case .bodyFatPercentage: "Body Fat"
        case .leanBodyMass: "Lean Body Mass"
        case .dietaryCarbohydrates: "Carbohydrates"
        case .dietarySugar: "Sugar Intake"
        case .dietaryFiber: "Fiber Intake"
        case .dietaryProtein: "Protein"
        case .dietaryFatTotal: "Total Fat"
        case .oxygenSaturation: "SpO2"
        case .respiratoryRate: "Respiratory Rate"
        case .peakExpiratoryFlowRate: "Peak Flow"
        case .forcedVitalCapacity: "Vital Capacity"
        case .sleepDuration: "Sleep Duration"
        case .sleepHeartRate: "Sleep Heart Rate"
        case .bodyTemperature: "Body Temperature"
        case .bloodAlcoholContent: "Blood Alcohol"
        case .electrodermalActivity: "Electrodermal"
        case .environmentalAudioExposure: "Env. Noise"
        case .headphoneAudioExposure: "Headphone Noise"
        case .walkingSpeed: "Walking Speed"
        case .walkingStepLength: "Step Length"
        case .walkingDoubleSupportPercentage: "Double Support"
        case .walkingAsymmetryPercentage: "Walk Asymmetry"
        case .sixMinuteWalkTestDistance: "6-Min Walk"
        case .stairAscentSpeed: "Stair Ascent"
        case .stairDescentSpeed: "Stair Descent"
        case .numberOfTimesFallen: "Falls"
        case .basalBodyTemperature: "Basal Temp"
        case .waterIntake: "Water Intake"
        case .mindfulMinutes: "Mindful Minutes"
        case .handwashingDuration: "Handwashing"
        case .uvExposure: "UV Exposure"
        }
    }

    var unit: HKUnit {
        switch self {
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage, .sleepHeartRate:
            HKUnit.count().unitDivided(by: .minute())
        case .heartRateVariability: .secondUnit(with: .milli)
        case .bloodPressureSystolic, .bloodPressureDiastolic: .millimeterOfMercury()
        case .stepCount, .flightsClimbed, .numberOfTimesFallen: .count()
        case .activeEnergy: .kilocalorie()
        case .exerciseMinutes, .standHours, .appleStandTime, .mindfulMinutes, .handwashingDuration:
            .minute()
        case .distanceWalkingRunning, .sixMinuteWalkTestDistance: .meter()
        case .bloodGlucose: HKUnit.gramUnit(with: .milli).unitDivided(by: .literUnit(with: .deci))
        case .bodyMass, .leanBodyMass: .gramUnit(with: .kilo)
        case .bodyMassIndex: .count()
        case .bodyFatPercentage, .oxygenSaturation, .walkingDoubleSupportPercentage,
             .walkingAsymmetryPercentage: .percent()
        case .dietaryCarbohydrates, .dietarySugar, .dietaryFiber, .dietaryProtein, .dietaryFatTotal:
            .gram()
        case .respiratoryRate: HKUnit.count().unitDivided(by: .minute())
        case .peakExpiratoryFlowRate: HKUnit.liter().unitDivided(by: .minute())
        case .forcedVitalCapacity: .liter()
        case .sleepDuration: .hour()
        case .bodyTemperature, .basalBodyTemperature: .degreeCelsius()
        case .bloodAlcoholContent: .percent()
        case .electrodermalActivity: .siemen()
        case .environmentalAudioExposure, .headphoneAudioExposure: .decibelAWeightedSoundPressureLevel()
        case .walkingSpeed: HKUnit.meter().unitDivided(by: .second())
        case .walkingStepLength: .meter()
        case .stairAscentSpeed, .stairDescentSpeed: HKUnit.meter().unitDivided(by: .second())
        case .waterIntake: .liter()
        case .uvExposure: .count()
        }
    }

    var quantityType: HKQuantityType {
        switch self {
        case .heartRate: HKQuantityType(.heartRate)
        case .heartRateVariability: HKQuantityType(.heartRateVariabilitySDNN)
        case .restingHeartRate: HKQuantityType(.restingHeartRate)
        case .walkingHeartRateAverage: HKQuantityType(.walkingHeartRateAverage)
        case .bloodPressureSystolic: HKQuantityType(.bloodPressureSystolic)
        case .bloodPressureDiastolic: HKQuantityType(.bloodPressureDiastolic)
        case .stepCount: HKQuantityType(.stepCount)
        case .activeEnergy: HKQuantityType(.activeEnergyBurned)
        case .exerciseMinutes: HKQuantityType(.appleExerciseTime)
        case .standHours: HKQuantityType(.appleStandTime)
        case .distanceWalkingRunning: HKQuantityType(.distanceWalkingRunning)
        case .flightsClimbed: HKQuantityType(.flightsClimbed)
        case .appleStandTime: HKQuantityType(.appleStandTime)
        case .bloodGlucose: HKQuantityType(.bloodGlucose)
        case .bodyMass: HKQuantityType(.bodyMass)
        case .bodyMassIndex: HKQuantityType(.bodyMassIndex)
        case .bodyFatPercentage: HKQuantityType(.bodyFatPercentage)
        case .leanBodyMass: HKQuantityType(.leanBodyMass)
        case .dietaryCarbohydrates: HKQuantityType(.dietaryCarbohydrates)
        case .dietarySugar: HKQuantityType(.dietarySugar)
        case .dietaryFiber: HKQuantityType(.dietaryFiber)
        case .dietaryProtein: HKQuantityType(.dietaryProtein)
        case .dietaryFatTotal: HKQuantityType(.dietaryFatTotal)
        case .oxygenSaturation: HKQuantityType(.oxygenSaturation)
        case .respiratoryRate: HKQuantityType(.respiratoryRate)
        case .peakExpiratoryFlowRate: HKQuantityType(.peakExpiratoryFlowRate)
        case .forcedVitalCapacity: HKQuantityType(.forcedVitalCapacity)
        case .sleepDuration: HKQuantityType(.appleSleepingWristTemperature)
        case .sleepHeartRate: HKQuantityType(.heartRate)
        case .bodyTemperature: HKQuantityType(.bodyTemperature)
        case .bloodAlcoholContent: HKQuantityType(.bloodAlcoholContent)
        case .electrodermalActivity: HKQuantityType(.electrodermalActivity)
        case .environmentalAudioExposure: HKQuantityType(.environmentalAudioExposure)
        case .headphoneAudioExposure: HKQuantityType(.headphoneAudioExposure)
        case .walkingSpeed: HKQuantityType(.walkingSpeed)
        case .walkingStepLength: HKQuantityType(.walkingStepLength)
        case .walkingDoubleSupportPercentage: HKQuantityType(.walkingDoubleSupportPercentage)
        case .walkingAsymmetryPercentage: HKQuantityType(.walkingAsymmetryPercentage)
        case .sixMinuteWalkTestDistance: HKQuantityType(.sixMinuteWalkTestDistance)
        case .stairAscentSpeed: HKQuantityType(.stairAscentSpeed)
        case .stairDescentSpeed: HKQuantityType(.stairDescentSpeed)
        case .numberOfTimesFallen: HKQuantityType(.numberOfTimesFallen)
        case .basalBodyTemperature: HKQuantityType(.basalBodyTemperature)
        case .waterIntake: HKQuantityType(.dietaryWater)
        case .mindfulMinutes: HKQuantityType(.appleExerciseTime)
        case .handwashingDuration: HKQuantityType(.appleExerciseTime)
        case .uvExposure: HKQuantityType(.uvExposure)
        }
    }

    var unitLabel: String {
        switch self {
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage, .sleepHeartRate: "bpm"
        case .heartRateVariability: "ms"
        case .bloodPressureSystolic, .bloodPressureDiastolic: "mmHg"
        case .stepCount: "steps"
        case .activeEnergy: "kcal"
        case .exerciseMinutes, .mindfulMinutes: "min"
        case .standHours, .appleStandTime: "hrs"
        case .distanceWalkingRunning, .sixMinuteWalkTestDistance: "m"
        case .flightsClimbed: "flights"
        case .bloodGlucose: "mg/dL"
        case .bodyMass, .leanBodyMass: "kg"
        case .bodyMassIndex: ""
        case .bodyFatPercentage: "%"
        case .dietaryCarbohydrates, .dietarySugar, .dietaryFiber, .dietaryProtein, .dietaryFatTotal: "g"
        case .oxygenSaturation: "%"
        case .respiratoryRate: "br/min"
        case .peakExpiratoryFlowRate: "L/min"
        case .forcedVitalCapacity: "L"
        case .sleepDuration: "hrs"
        case .bodyTemperature, .basalBodyTemperature: "°C"
        case .bloodAlcoholContent: "%"
        case .electrodermalActivity: "μS"
        case .environmentalAudioExposure, .headphoneAudioExposure: "dB"
        case .walkingSpeed: "m/s"
        case .walkingStepLength: "m"
        case .walkingDoubleSupportPercentage, .walkingAsymmetryPercentage: "%"
        case .stairAscentSpeed, .stairDescentSpeed: "m/s"
        case .numberOfTimesFallen: "falls"
        case .waterIntake: "L"
        case .handwashingDuration: "sec"
        case .uvExposure: "index"
        }
    }

    var iconName: String {
        switch self {
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage, .sleepHeartRate: "heart.fill"
        case .heartRateVariability: "waveform.path.ecg"
        case .bloodPressureSystolic, .bloodPressureDiastolic: "gauge.with.dots.needle.bottom.50percent"
        case .stepCount: "figure.walk"
        case .activeEnergy: "flame.fill"
        case .exerciseMinutes: "figure.run"
        case .standHours, .appleStandTime: "figure.stand"
        case .distanceWalkingRunning: "map.fill"
        case .flightsClimbed: "figure.stairs"
        case .bloodGlucose: "drop.fill"
        case .bodyMass: "scalemass.fill"
        case .bodyMassIndex: "number.circle.fill"
        case .bodyFatPercentage: "percent"
        case .leanBodyMass: "figure.strengthtraining.traditional"
        case .dietaryCarbohydrates: "fork.knife"
        case .dietarySugar: "cube.fill"
        case .dietaryFiber: "leaf.fill"
        case .dietaryProtein: "fish.fill"
        case .dietaryFatTotal: "drop.triangle.fill"
        case .oxygenSaturation: "lungs.fill"
        case .respiratoryRate: "wind"
        case .peakExpiratoryFlowRate: "arrow.up.right.circle.fill"
        case .forcedVitalCapacity: "arrow.up.and.down.circle.fill"
        case .sleepDuration: "bed.double.fill"
        case .bodyTemperature, .basalBodyTemperature: "thermometer.medium"
        case .bloodAlcoholContent: "wineglass.fill"
        case .electrodermalActivity: "bolt.fill"
        case .environmentalAudioExposure: "speaker.wave.3.fill"
        case .headphoneAudioExposure: "headphones"
        case .walkingSpeed: "speedometer"
        case .walkingStepLength: "ruler.fill"
        case .walkingDoubleSupportPercentage: "figure.walk.arrival"
        case .walkingAsymmetryPercentage: "figure.walk.diamond.fill"
        case .sixMinuteWalkTestDistance: "figure.walk.circle.fill"
        case .stairAscentSpeed: "arrow.up"
        case .stairDescentSpeed: "arrow.down"
        case .numberOfTimesFallen: "figure.fall"
        case .waterIntake: "drop.fill"
        case .mindfulMinutes: "brain.head.profile.fill"
        case .handwashingDuration: "hands.sparkles.fill"
        case .uvExposure: "sun.max.fill"
        }
    }

    var accentColor: String {
        switch self {
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage, .sleepHeartRate: "red"
        case .heartRateVariability: "purple"
        case .bloodPressureSystolic, .bloodPressureDiastolic: "orange"
        case .stepCount, .distanceWalkingRunning, .flightsClimbed: "teal"
        case .activeEnergy: "orange"
        case .exerciseMinutes, .standHours, .appleStandTime: "green"
        case .bloodGlucose: "blue"
        case .bodyMass, .bodyMassIndex, .bodyFatPercentage, .leanBodyMass: "green"
        case .dietaryCarbohydrates, .dietarySugar, .dietaryFiber, .dietaryProtein, .dietaryFatTotal: "brown"
        case .oxygenSaturation: "cyan"
        case .respiratoryRate, .peakExpiratoryFlowRate, .forcedVitalCapacity: "mint"
        case .sleepDuration: "purple"
        case .bodyTemperature, .basalBodyTemperature: "yellow"
        case .bloodAlcoholContent: "red"
        case .electrodermalActivity: "orange"
        case .environmentalAudioExposure, .headphoneAudioExposure: "blue"
        case .walkingSpeed, .walkingStepLength, .walkingDoubleSupportPercentage,
             .walkingAsymmetryPercentage, .sixMinuteWalkTestDistance,
             .stairAscentSpeed, .stairDescentSpeed: "teal"
        case .numberOfTimesFallen: "red"
        case .waterIntake: "cyan"
        case .mindfulMinutes: "purple"
        case .handwashingDuration: "blue"
        case .uvExposure: "yellow"
        }
    }

    var isCumulative: Bool {
        switch self {
        case .stepCount, .activeEnergy, .exerciseMinutes, .standHours,
             .distanceWalkingRunning, .flightsClimbed, .appleStandTime,
             .dietaryCarbohydrates, .dietarySugar, .dietaryFiber,
             .dietaryProtein, .dietaryFatTotal, .waterIntake,
             .mindfulMinutes, .handwashingDuration:
            true
        default:
            false
        }
    }

    static func metrics(for category: HealthMetricCategory) -> [HealthMetricType] {
        allCases.filter { $0.category == category }
    }
}
