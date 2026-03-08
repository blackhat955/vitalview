import Foundation

struct RiskAssessment: Identifiable, Sendable {
    let id = UUID()
    let condition: ChronicCondition
    let riskLevel: RiskLevel
    let confidence: Float
    let factors: [RiskFactor]
    let recommendedTests: [RecommendedTest]
    let preventionTips: [String]

    enum RiskLevel: Int, Comparable, Sendable {
        case low = 0
        case moderate = 1
        case elevated = 2
        case high = 3

        static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool {
            lhs.rawValue < rhs.rawValue
        }

        var label: String {
            switch self {
            case .low: "Low"
            case .moderate: "Moderate"
            case .elevated: "Elevated"
            case .high: "High"
            }
        }

        var color: String {
            switch self {
            case .low: "green"
            case .moderate: "yellow"
            case .elevated: "orange"
            case .high: "red"
            }
        }
    }
}

struct RiskFactor: Identifiable, Sendable {
    let id = UUID()
    let description: String
    let metric: HealthMetricType
    let currentValue: String
    let normalRange: String
    let isOutOfRange: Bool
}

struct RecommendedTest: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let description: String
    let urgency: Urgency
    let frequency: String

    enum Urgency: String, Sendable {
        case routine = "Routine"
        case soon = "Soon"
        case urgent = "Urgent"
    }
}

enum ChronicCondition: String, CaseIterable, Identifiable, Sendable {
    case diabetesType2 = "Type 2 Diabetes"
    case hypertension = "Hypertension"
    case heartDisease = "Cardiovascular Disease"
    case obesity = "Obesity"
    case sleepApnea = "Sleep Apnea"
    case copd = "COPD"
    case hearingLoss = "Hearing Loss"
    case osteoporosis = "Osteoporosis / Fall Risk"
    case metabolicSyndrome = "Metabolic Syndrome"
    case arrhythmia = "Arrhythmia"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .diabetesType2: "drop.fill"
        case .hypertension: "gauge.with.dots.needle.bottom.50percent"
        case .heartDisease: "heart.fill"
        case .obesity: "scalemass.fill"
        case .sleepApnea: "bed.double.fill"
        case .copd: "lungs.fill"
        case .hearingLoss: "ear.fill"
        case .osteoporosis: "figure.fall"
        case .metabolicSyndrome: "chart.bar.fill"
        case .arrhythmia: "waveform.path.ecg"
        }
    }

    var description: String {
        switch self {
        case .diabetesType2: "Risk of developing insulin resistance and chronically elevated blood sugar."
        case .hypertension: "Sustained high blood pressure increasing risk of stroke and heart attack."
        case .heartDisease: "Risk of coronary artery disease, heart failure, or other cardiac conditions."
        case .obesity: "Excess body fat increasing risk of multiple chronic conditions."
        case .sleepApnea: "Breathing repeatedly stops during sleep, linked to heart disease and fatigue."
        case .copd: "Progressive lung disease causing breathing difficulty."
        case .hearingLoss: "Gradual loss of hearing due to noise exposure or age."
        case .osteoporosis: "Weakened bones and increased fall risk, especially in elderly."
        case .metabolicSyndrome: "Cluster of conditions (high BP, sugar, cholesterol, belly fat) increasing heart disease risk."
        case .arrhythmia: "Irregular heart rhythm that may lead to stroke or heart failure."
        }
    }
}

actor HealthRiskAssessmentEngine {

    struct MetricSnapshot {
        let type: HealthMetricType
        let average: Float
        let latest: Float
        let min: Float
        let max: Float
        let trend: Float // positive = increasing
    }

    func assessRisks(metrics: [HealthMetricType: MetricSnapshot]) -> [RiskAssessment] {
        var assessments: [RiskAssessment] = []

        assessments.append(assessDiabetesRisk(metrics))
        assessments.append(assessHypertensionRisk(metrics))
        assessments.append(assessHeartDiseaseRisk(metrics))
        assessments.append(assessObesityRisk(metrics))
        assessments.append(assessSleepApneaRisk(metrics))
        assessments.append(assessCOPDRisk(metrics))
        assessments.append(assessHearingLossRisk(metrics))
        assessments.append(assessFallRisk(metrics))
        assessments.append(assessMetabolicSyndromeRisk(metrics))
        assessments.append(assessArrhythmiaRisk(metrics))

        return assessments
            .filter { $0.riskLevel != .low || !$0.factors.isEmpty }
            .sorted { $0.riskLevel > $1.riskLevel }
    }

    // MARK: - Diabetes Type 2

    private func assessDiabetesRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let glucose = m[.bloodGlucose] {
            if glucose.average > 126 {
                score += 3
                factors.append(RiskFactor(description: "Fasting glucose above diabetic threshold", metric: .bloodGlucose, currentValue: "\(Int(glucose.average)) mg/dL", normalRange: "70-100 mg/dL", isOutOfRange: true))
            } else if glucose.average > 100 {
                score += 1.5
                factors.append(RiskFactor(description: "Fasting glucose in pre-diabetic range", metric: .bloodGlucose, currentValue: "\(Int(glucose.average)) mg/dL", normalRange: "70-100 mg/dL", isOutOfRange: true))
            }
        }

        if let bmi = m[.bodyMassIndex], bmi.average > 30 {
            score += 1.5
            factors.append(RiskFactor(description: "BMI in obese range increases insulin resistance", metric: .bodyMassIndex, currentValue: String(format: "%.1f", bmi.average), normalRange: "18.5-24.9", isOutOfRange: true))
        }

        if let steps = m[.stepCount], steps.average < 5000 {
            score += 0.5
            factors.append(RiskFactor(description: "Low daily activity level", metric: .stepCount, currentValue: "\(Int(steps.average)) steps", normalRange: ">7,500 steps", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "HbA1c Test", description: "Measures average blood sugar over 2-3 months", urgency: score > 2 ? .soon : .routine, frequency: "Every 6-12 months"),
            RecommendedTest(name: "Fasting Glucose Test", description: "Blood sugar after 8-hour fast", urgency: .routine, frequency: "Annually"),
            RecommendedTest(name: "Oral Glucose Tolerance Test", description: "Measures glucose response after drinking sugar solution", urgency: score > 3 ? .soon : .routine, frequency: "As recommended"),
        ]

        let tips = [
            "Maintain a balanced diet low in refined sugars",
            "Aim for 150+ minutes of moderate exercise per week",
            "Monitor blood glucose regularly if in pre-diabetic range",
            "Maintain healthy weight — even 5-7% weight loss reduces risk significantly"
        ]

        return RiskAssessment(condition: .diabetesType2, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Hypertension

    private func assessHypertensionRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let sys = m[.bloodPressureSystolic] {
            if sys.average >= 140 {
                score += 3
                factors.append(RiskFactor(description: "Systolic BP in hypertensive range", metric: .bloodPressureSystolic, currentValue: "\(Int(sys.average)) mmHg", normalRange: "<120 mmHg", isOutOfRange: true))
            } else if sys.average >= 130 {
                score += 1.5
                factors.append(RiskFactor(description: "Systolic BP elevated", metric: .bloodPressureSystolic, currentValue: "\(Int(sys.average)) mmHg", normalRange: "<120 mmHg", isOutOfRange: true))
            }
        }

        if let dia = m[.bloodPressureDiastolic], dia.average >= 90 {
            score += 2
            factors.append(RiskFactor(description: "Diastolic BP elevated", metric: .bloodPressureDiastolic, currentValue: "\(Int(dia.average)) mmHg", normalRange: "<80 mmHg", isOutOfRange: true))
        }

        if let rhr = m[.restingHeartRate], rhr.average > 80 {
            score += 0.5
            factors.append(RiskFactor(description: "Elevated resting heart rate", metric: .restingHeartRate, currentValue: "\(Int(rhr.average)) bpm", normalRange: "60-80 bpm", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "24-Hour Ambulatory BP Monitoring", description: "Continuous blood pressure tracking", urgency: score > 2 ? .soon : .routine, frequency: "As recommended"),
            RecommendedTest(name: "Kidney Function Test", description: "Check for hypertension-related kidney damage", urgency: .routine, frequency: "Annually"),
            RecommendedTest(name: "Lipid Panel", description: "Cholesterol levels to assess cardiovascular risk", urgency: .routine, frequency: "Every 1-2 years"),
        ]

        let tips = [
            "Reduce sodium intake to less than 2,300mg/day",
            "Regular aerobic exercise (30 min, 5 days/week)",
            "Limit alcohol consumption",
            "Practice stress management techniques"
        ]

        return RiskAssessment(condition: .hypertension, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Heart Disease

    private func assessHeartDiseaseRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let hrv = m[.heartRateVariability], hrv.average < 20 {
            score += 2
            factors.append(RiskFactor(description: "Low HRV indicates reduced cardiac autonomic function", metric: .heartRateVariability, currentValue: "\(Int(hrv.average)) ms", normalRange: ">30 ms", isOutOfRange: true))
        }

        if let rhr = m[.restingHeartRate], rhr.average > 90 {
            score += 1.5
            factors.append(RiskFactor(description: "Persistently elevated resting heart rate", metric: .restingHeartRate, currentValue: "\(Int(rhr.average)) bpm", normalRange: "60-80 bpm", isOutOfRange: true))
        }

        if let spo2 = m[.oxygenSaturation], spo2.average < 0.95 {
            score += 1
            factors.append(RiskFactor(description: "Below-normal blood oxygen levels", metric: .oxygenSaturation, currentValue: String(format: "%.1f%%", spo2.average * 100), normalRange: ">95%", isOutOfRange: true))
        }

        if let steps = m[.stepCount], steps.average < 4000 {
            score += 1
            factors.append(RiskFactor(description: "Sedentary lifestyle is a major cardiac risk factor", metric: .stepCount, currentValue: "\(Int(steps.average)) steps/day", normalRange: ">7,500 steps", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "ECG / EKG", description: "Detects heart rhythm abnormalities", urgency: score > 2 ? .soon : .routine, frequency: "Annually after 40"),
            RecommendedTest(name: "Echocardiogram", description: "Ultrasound of heart structure and function", urgency: score > 3 ? .soon : .routine, frequency: "As recommended"),
            RecommendedTest(name: "Coronary Calcium Score", description: "CT scan measuring calcium in coronary arteries", urgency: .routine, frequency: "Every 3-5 years after 40"),
        ]

        let tips = [
            "Maintain regular cardiovascular exercise",
            "Follow a heart-healthy Mediterranean-style diet",
            "Monitor and manage blood pressure",
            "Get adequate sleep (7-9 hours)"
        ]

        return RiskAssessment(condition: .heartDisease, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Obesity

    private func assessObesityRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let bmi = m[.bodyMassIndex] {
            if bmi.average >= 30 { score += 3; factors.append(RiskFactor(description: "BMI in obese range", metric: .bodyMassIndex, currentValue: String(format: "%.1f", bmi.average), normalRange: "18.5-24.9", isOutOfRange: true)) }
            else if bmi.average >= 25 { score += 1.5; factors.append(RiskFactor(description: "BMI in overweight range", metric: .bodyMassIndex, currentValue: String(format: "%.1f", bmi.average), normalRange: "18.5-24.9", isOutOfRange: true)) }
        }

        if let bf = m[.bodyFatPercentage], bf.average > 0.30 {
            score += 1.5
            factors.append(RiskFactor(description: "Elevated body fat percentage", metric: .bodyFatPercentage, currentValue: String(format: "%.0f%%", bf.average * 100), normalRange: "10-25%", isOutOfRange: true))
        }

        if let cal = m[.activeEnergy], cal.average < 200 {
            score += 1
            factors.append(RiskFactor(description: "Low daily calorie burn from activity", metric: .activeEnergy, currentValue: "\(Int(cal.average)) kcal", normalRange: ">300 kcal", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "Comprehensive Metabolic Panel", description: "Blood test for glucose, electrolytes, kidney/liver function", urgency: .routine, frequency: "Annually"),
            RecommendedTest(name: "Thyroid Function Test", description: "Rule out thyroid-related weight gain", urgency: .routine, frequency: "Every 2 years"),
        ]

        let tips = ["Track caloric intake and aim for a balanced diet", "Increase daily physical activity gradually", "Consult a nutritionist for personalized meal plans", "Set realistic weight loss goals (0.5-1 kg/week)"]

        return RiskAssessment(condition: .obesity, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Sleep Apnea

    private func assessSleepApneaRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let spo2 = m[.oxygenSaturation], spo2.min < 0.90 {
            score += 2.5
            factors.append(RiskFactor(description: "SpO2 drops below 90% during recording periods", metric: .oxygenSaturation, currentValue: String(format: "%.0f%%", spo2.min * 100), normalRange: ">94%", isOutOfRange: true))
        }

        if let rhr = m[.restingHeartRate], rhr.average > 85 {
            score += 1
            factors.append(RiskFactor(description: "Elevated resting HR may indicate sleep-disordered breathing", metric: .restingHeartRate, currentValue: "\(Int(rhr.average)) bpm", normalRange: "<80 bpm", isOutOfRange: true))
        }

        if let bmi = m[.bodyMassIndex], bmi.average > 30 {
            score += 1.5
            factors.append(RiskFactor(description: "Obesity is the strongest risk factor for sleep apnea", metric: .bodyMassIndex, currentValue: String(format: "%.1f", bmi.average), normalRange: "<25", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "Polysomnography (Sleep Study)", description: "Overnight sleep lab test monitoring breathing, oxygen, and brain activity", urgency: score > 2 ? .soon : .routine, frequency: "As recommended"),
            RecommendedTest(name: "Home Sleep Apnea Test", description: "Simplified at-home breathing monitor", urgency: score > 1 ? .soon : .routine, frequency: "As recommended"),
        ]

        let tips = ["Sleep on your side rather than your back", "Maintain healthy weight", "Avoid alcohol and sedatives before bed", "Keep a regular sleep schedule"]

        return RiskAssessment(condition: .sleepApnea, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - COPD

    private func assessCOPDRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let rr = m[.respiratoryRate], rr.average > 20 {
            score += 1.5
            factors.append(RiskFactor(description: "Elevated respiratory rate at rest", metric: .respiratoryRate, currentValue: "\(Int(rr.average)) br/min", normalRange: "12-20 br/min", isOutOfRange: true))
        }

        if let spo2 = m[.oxygenSaturation], spo2.average < 0.94 {
            score += 2
            factors.append(RiskFactor(description: "Chronically low blood oxygen", metric: .oxygenSaturation, currentValue: String(format: "%.1f%%", spo2.average * 100), normalRange: ">95%", isOutOfRange: true))
        }

        if let pef = m[.peakExpiratoryFlowRate], pef.average < 350 {
            score += 2
            factors.append(RiskFactor(description: "Reduced peak expiratory flow", metric: .peakExpiratoryFlowRate, currentValue: String(format: "%.0f L/min", pef.average), normalRange: ">400 L/min", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "Spirometry", description: "Lung function test measuring airflow", urgency: score > 2 ? .soon : .routine, frequency: "Annually if at risk"),
            RecommendedTest(name: "Chest X-Ray", description: "Imaging to check for lung damage", urgency: .routine, frequency: "As recommended"),
            RecommendedTest(name: "Arterial Blood Gas", description: "Measures oxygen and CO2 in blood", urgency: score > 3 ? .urgent : .routine, frequency: "As needed"),
        ]

        let tips = ["Avoid smoking and secondhand smoke", "Use air purifiers in polluted environments", "Practice breathing exercises", "Stay up to date on pneumonia and flu vaccines"]

        return RiskAssessment(condition: .copd, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Hearing Loss

    private func assessHearingLossRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let env = m[.environmentalAudioExposure], env.average > 80 {
            score += 2
            factors.append(RiskFactor(description: "Environmental noise exposure above safe levels", metric: .environmentalAudioExposure, currentValue: "\(Int(env.average)) dB", normalRange: "<80 dB", isOutOfRange: true))
        }

        if let hp = m[.headphoneAudioExposure], hp.average > 85 {
            score += 2.5
            factors.append(RiskFactor(description: "Headphone volume consistently too high", metric: .headphoneAudioExposure, currentValue: "\(Int(hp.average)) dB", normalRange: "<85 dB", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "Audiometry", description: "Comprehensive hearing test", urgency: score > 2 ? .soon : .routine, frequency: "Every 2 years"),
        ]

        let tips = ["Use noise-canceling headphones at lower volumes", "Wear ear protection in loud environments", "Follow the 60/60 rule: 60% volume for 60 minutes max", "Take listening breaks"]

        return RiskAssessment(condition: .hearingLoss, riskLevel: riskLevel(score), confidence: min(score / 4, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Fall Risk / Osteoporosis

    private func assessFallRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let falls = m[.numberOfTimesFallen], falls.latest > 0 {
            score += 3
            factors.append(RiskFactor(description: "Recent fall detected", metric: .numberOfTimesFallen, currentValue: "\(Int(falls.latest)) falls", normalRange: "0", isOutOfRange: true))
        }

        if let asym = m[.walkingAsymmetryPercentage], asym.average > 0.15 {
            score += 1.5
            factors.append(RiskFactor(description: "Walking asymmetry above normal range", metric: .walkingAsymmetryPercentage, currentValue: String(format: "%.0f%%", asym.average * 100), normalRange: "<15%", isOutOfRange: true))
        }

        if let ds = m[.walkingDoubleSupportPercentage], ds.average > 0.35 {
            score += 1
            factors.append(RiskFactor(description: "High double support time indicates balance issues", metric: .walkingDoubleSupportPercentage, currentValue: String(format: "%.0f%%", ds.average * 100), normalRange: "<30%", isOutOfRange: true))
        }

        if let speed = m[.walkingSpeed], speed.average < 0.8 {
            score += 1
            factors.append(RiskFactor(description: "Slow walking speed is a fall risk indicator", metric: .walkingSpeed, currentValue: String(format: "%.2f m/s", speed.average), normalRange: ">1.0 m/s", isOutOfRange: true))
        }

        let tests = [
            RecommendedTest(name: "DEXA Bone Density Scan", description: "Measures bone mineral density", urgency: score > 2 ? .soon : .routine, frequency: "Every 2 years after 50"),
            RecommendedTest(name: "Timed Up and Go Test", description: "Functional mobility assessment", urgency: score > 3 ? .soon : .routine, frequency: "Annually"),
            RecommendedTest(name: "Vitamin D Level", description: "Low vitamin D linked to bone weakness", urgency: .routine, frequency: "Annually"),
        ]

        let tips = ["Practice balance exercises daily", "Ensure adequate calcium and vitamin D intake", "Remove trip hazards at home", "Wear supportive footwear"]

        return RiskAssessment(condition: .osteoporosis, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Metabolic Syndrome

    private func assessMetabolicSyndromeRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let glucose = m[.bloodGlucose], glucose.average > 100 { score += 1.5; factors.append(RiskFactor(description: "Elevated fasting glucose", metric: .bloodGlucose, currentValue: "\(Int(glucose.average)) mg/dL", normalRange: "<100 mg/dL", isOutOfRange: true)) }
        if let sys = m[.bloodPressureSystolic], sys.average > 130 { score += 1.5; factors.append(RiskFactor(description: "Elevated blood pressure", metric: .bloodPressureSystolic, currentValue: "\(Int(sys.average)) mmHg", normalRange: "<130 mmHg", isOutOfRange: true)) }
        if let bmi = m[.bodyMassIndex], bmi.average > 28 { score += 1.5; factors.append(RiskFactor(description: "Elevated BMI suggesting central obesity", metric: .bodyMassIndex, currentValue: String(format: "%.1f", bmi.average), normalRange: "<25", isOutOfRange: true)) }

        let tests = [
            RecommendedTest(name: "Lipid Panel", description: "Triglycerides and HDL cholesterol", urgency: .routine, frequency: "Every 1-2 years"),
            RecommendedTest(name: "Waist Circumference", description: "Measure central obesity", urgency: .routine, frequency: "Every visit"),
            RecommendedTest(name: "Fasting Insulin Level", description: "Check for insulin resistance", urgency: score > 2 ? .soon : .routine, frequency: "Annually"),
        ]

        let tips = ["Reduce processed food and refined carbs", "Increase fiber intake", "Exercise at least 150 minutes per week", "Manage stress levels"]

        return RiskAssessment(condition: .metabolicSyndrome, riskLevel: riskLevel(score), confidence: min(score / 4.5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Arrhythmia

    private func assessArrhythmiaRisk(_ m: [HealthMetricType: MetricSnapshot]) -> RiskAssessment {
        var factors: [RiskFactor] = []
        var score: Float = 0

        if let hrv = m[.heartRateVariability], hrv.average < 15 {
            score += 2
            factors.append(RiskFactor(description: "Very low HRV may indicate autonomic dysfunction", metric: .heartRateVariability, currentValue: "\(Int(hrv.average)) ms", normalRange: ">25 ms", isOutOfRange: true))
        }

        if let hr = m[.heartRate] {
            if hr.max > 150 { score += 1.5; factors.append(RiskFactor(description: "Heart rate spikes detected at rest", metric: .heartRate, currentValue: "\(Int(hr.max)) bpm max", normalRange: "<100 bpm at rest", isOutOfRange: true)) }
            if hr.min < 40 { score += 1.5; factors.append(RiskFactor(description: "Very low heart rate episodes (bradycardia)", metric: .heartRate, currentValue: "\(Int(hr.min)) bpm min", normalRange: ">50 bpm", isOutOfRange: true)) }
        }

        let tests = [
            RecommendedTest(name: "12-Lead ECG", description: "Detailed heart rhythm recording", urgency: score > 2 ? .soon : .routine, frequency: "Annually"),
            RecommendedTest(name: "Holter Monitor (24-48hr)", description: "Continuous heart rhythm monitoring", urgency: score > 3 ? .urgent : .routine, frequency: "As recommended"),
            RecommendedTest(name: "Electrolyte Panel", description: "Imbalances can trigger arrhythmias", urgency: .routine, frequency: "Annually"),
        ]

        let tips = ["Limit caffeine and alcohol", "Manage stress and anxiety", "Get regular sleep", "Report palpitations or dizziness to your doctor"]

        return RiskAssessment(condition: .arrhythmia, riskLevel: riskLevel(score), confidence: min(score / 5, 1), factors: factors, recommendedTests: tests, preventionTips: tips)
    }

    // MARK: - Helper

    private func riskLevel(_ score: Float) -> RiskAssessment.RiskLevel {
        if score >= 4 { return .high }
        if score >= 2.5 { return .elevated }
        if score >= 1 { return .moderate }
        return .low
    }
}
