import Foundation

// MARK: - Q&A Response

struct QAResponse: Identifiable, Sendable {
    let id = UUID()
    let answer: String
    let relatedMetrics: [HealthMetricType]
    let confidence: Confidence
    let suggestions: [String]

    enum Confidence: String, Sendable {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
    }
}

// MARK: - Chat Message

struct ChatMessage: Identifiable, Sendable {
    let id = UUID()
    let content: String
    let isUser: Bool
    let relatedMetrics: [HealthMetricType]
    let timestamp: Date = Date()
    let suggestions: [String]

    init(content: String, isUser: Bool, relatedMetrics: [HealthMetricType] = [], suggestions: [String] = []) {
        self.content = content
        self.isUser = isUser
        self.relatedMetrics = relatedMetrics
        self.suggestions = suggestions
    }
}

// MARK: - Health Q&A Engine

struct HealthQAEngine: Sendable {

    // Clinical reference ranges
    private static let ranges: [HealthMetricType: ClosedRange<Double>] = [
        .heartRate: 60...100,
        .restingHeartRate: 50...80,
        .heartRateVariability: 20...100,
        .bloodPressureSystolic: 90...120,
        .bloodPressureDiastolic: 60...80,
        .bloodGlucose: 70...100,
        .oxygenSaturation: 0.95...1.0,
        .respiratoryRate: 12...20,
        .bodyTemperature: 36.1...37.2,
        .bodyMassIndex: 18.5...25.0,
        .stepCount: 7000...15000,
        .sleepDuration: 7...9,
        .waterIntake: 2.0...3.5,
    ]

    func answer(question: String, metrics: [MetricCardData]) -> QAResponse {
        let q = question.lowercased()

        // Heart-related
        if q.contains("heart rate") && (q.contains("high") || q.contains("fast") || q.contains("why")) {
            return answerHeartRateHigh(metrics)
        }
        if q.contains("heart") && (q.contains("health") || q.contains("how")) {
            return answerHeartHealth(metrics)
        }
        if q.contains("blood pressure") || q.contains("bp") {
            return answerBloodPressure(metrics)
        }
        if q.contains("hrv") || q.contains("heart rate variability") {
            return answerHRV(metrics)
        }

        // Sleep
        if q.contains("sleep") {
            return answerSleep(metrics)
        }

        // Activity
        if q.contains("exercise") || q.contains("active") || q.contains("workout") {
            return answerExercise(metrics)
        }
        if q.contains("step") || q.contains("walk") {
            return answerSteps(metrics)
        }

        // Weight/BMI
        if q.contains("weight") || q.contains("bmi") || q.contains("body mass") {
            return answerWeight(metrics)
        }

        // Water
        if q.contains("water") || q.contains("hydra") {
            return answerWater(metrics)
        }

        // Blood glucose
        if q.contains("glucose") || q.contains("blood sugar") || q.contains("diabetes") {
            return answerGlucose(metrics)
        }

        // Oxygen
        if q.contains("oxygen") || q.contains("spo2") || q.contains("breath") {
            return answerOxygen(metrics)
        }

        // Summary
        if q.contains("summary") || q.contains("overview") || q.contains("how am i") || q.contains("overall") {
            return answerSummary(metrics)
        }

        // Best/worst metric
        if q.contains("best") || q.contains("improve") || q.contains("worst") {
            return answerBestWorst(metrics)
        }

        // Compared to last week
        if q.contains("compare") || q.contains("last week") || q.contains("trend") {
            return answerTrends(metrics)
        }

        // Correlations
        if q.contains("affect") || q.contains("correlat") || q.contains("relat") {
            return answerCorrelations(metrics)
        }

        // Fallback
        return QAResponse(
            answer: "I can help you understand your health data. Try asking about your heart rate, sleep, exercise, weight, blood pressure, blood glucose, oxygen levels, or ask for a health summary.",
            relatedMetrics: [],
            confidence: .low,
            suggestions: [
                "How is my heart health?",
                "Am I getting enough sleep?",
                "Give me a health summary",
                "Am I drinking enough water?"
            ]
        )
    }

    // MARK: - Answer Generators

    private func answerHeartRateHigh(_ metrics: [MetricCardData]) -> QAResponse {
        let hr = findMetric(.heartRate, in: metrics)
        let rhr = findMetric(.restingHeartRate, in: metrics)
        let steps = findMetric(.stepCount, in: metrics)
        let sleep = findMetric(.sleepDuration, in: metrics)

        var parts: [String] = []

        if let hr = hr {
            let status = hr.currentValue > 100 ? "above normal (>100 bpm)" : hr.currentValue < 60 ? "below normal (<60 bpm)" : "within normal range (60-100 bpm)"
            parts.append("Your current heart rate is \(hr.formattedValue) bpm, which is \(status).")
        }

        if let steps = steps, steps.currentValue > 8000 {
            parts.append("Your high step count (\(steps.formattedValue)) suggests recent physical activity, which naturally elevates heart rate.")
        }

        if let sleep = sleep, sleep.currentValue < 6 {
            parts.append("Poor sleep (\(sleep.formattedValue) hrs) can increase resting heart rate. Try to get 7-9 hours.")
        }

        if let rhr = rhr {
            if rhr.currentValue > 80 {
                parts.append("Your resting heart rate of \(rhr.formattedValue) bpm is elevated. Regular aerobic exercise can help lower it over time.")
            }
        }

        if parts.isEmpty {
            parts.append("I don't have enough heart rate data to provide a detailed analysis. Make sure your device is recording heart rate regularly.")
        }

        return QAResponse(
            answer: parts.joined(separator: "\n\n"),
            relatedMetrics: [.heartRate, .restingHeartRate, .stepCount, .sleepDuration].filter { findMetric($0, in: metrics) != nil },
            confidence: hr != nil ? .high : .low,
            suggestions: ["How is my heart health?", "What affects my heart rate?", "How is my sleep?"]
        )
    }

    private func answerHeartHealth(_ metrics: [MetricCardData]) -> QAResponse {
        var parts: [String] = []
        var score = 0
        var total = 0

        if let hr = findMetric(.heartRate, in: metrics) {
            total += 1
            if (60...100).contains(hr.currentValue) { score += 1 }
            parts.append("Heart Rate: \(hr.formattedValue) bpm — \(inRange(hr.currentValue, 60...100))")
        }
        if let rhr = findMetric(.restingHeartRate, in: metrics) {
            total += 1
            if (50...80).contains(rhr.currentValue) { score += 1 }
            parts.append("Resting HR: \(rhr.formattedValue) bpm — \(inRange(rhr.currentValue, 50...80))")
        }
        if let hrv = findMetric(.heartRateVariability, in: metrics) {
            total += 1
            if hrv.currentValue > 30 { score += 1 }
            parts.append("HRV: \(hrv.formattedValue) ms — \(hrv.currentValue > 30 ? "Good" : "Low (suggests stress or fatigue)")")
        }
        if let bps = findMetric(.bloodPressureSystolic, in: metrics) {
            total += 1
            if bps.currentValue < 130 { score += 1 }
            parts.append("BP Systolic: \(bps.formattedValue) mmHg — \(bps.currentValue < 120 ? "Normal" : bps.currentValue < 130 ? "Elevated" : "High")")
        }

        let grade = total > 0 ? (Double(score) / Double(total) * 100) : 0
        let gradeLabel = grade >= 80 ? "Good" : grade >= 50 ? "Fair" : "Needs attention"

        var answer = "Heart Health Score: \(Int(grade))% (\(gradeLabel))\n\n"
        answer += parts.joined(separator: "\n")

        return QAResponse(
            answer: answer,
            relatedMetrics: [.heartRate, .restingHeartRate, .heartRateVariability, .bloodPressureSystolic],
            confidence: total >= 2 ? .high : .medium,
            suggestions: ["Why is my heart rate high?", "How can I improve my HRV?", "Tell me about my blood pressure"]
        )
    }

    private func answerBloodPressure(_ metrics: [MetricCardData]) -> QAResponse {
        let sys = findMetric(.bloodPressureSystolic, in: metrics)
        let dia = findMetric(.bloodPressureDiastolic, in: metrics)

        var parts: [String] = []
        if let sys = sys, let dia = dia {
            parts.append("Your blood pressure is \(sys.formattedValue)/\(dia.formattedValue) mmHg.")
            if sys.currentValue < 120 && dia.currentValue < 80 {
                parts.append("This is in the normal range. Keep up the good work!")
            } else if sys.currentValue < 130 || dia.currentValue < 85 {
                parts.append("This is slightly elevated. Reducing sodium, exercising regularly, and managing stress can help.")
            } else {
                parts.append("This is in the high range. Consider discussing with your doctor about monitoring and lifestyle changes.")
            }
        } else {
            parts.append("No blood pressure data available. Consider using a compatible blood pressure monitor with HealthKit.")
        }

        return QAResponse(
            answer: parts.joined(separator: "\n\n"),
            relatedMetrics: [.bloodPressureSystolic, .bloodPressureDiastolic],
            confidence: sys != nil ? .high : .low,
            suggestions: ["How is my heart health?", "Give me a health summary"]
        )
    }

    private func answerHRV(_ metrics: [MetricCardData]) -> QAResponse {
        guard let hrv = findMetric(.heartRateVariability, in: metrics) else {
            return QAResponse(answer: "No HRV data available. HRV is measured by Apple Watch during sleep and rest.", relatedMetrics: [.heartRateVariability], confidence: .low, suggestions: ["How is my heart health?"])
        }
        var text = "Your HRV is \(hrv.formattedValue) ms. "
        if hrv.currentValue > 50 { text += "This is a good level, indicating your body is adapting well to stress." }
        else if hrv.currentValue > 30 { text += "This is moderate. Regular exercise and good sleep can help improve it." }
        else { text += "This is on the low side, which can indicate fatigue, stress, or poor recovery. Prioritize rest and stress management." }

        return QAResponse(answer: text, relatedMetrics: [.heartRateVariability, .sleepDuration], confidence: .high, suggestions: ["How is my sleep?", "How is my heart health?"])
    }

    private func answerSleep(_ metrics: [MetricCardData]) -> QAResponse {
        guard let sleep = findMetric(.sleepDuration, in: metrics) else {
            return QAResponse(answer: "No sleep data available. Wear your Apple Watch to bed to track sleep duration.", relatedMetrics: [.sleepDuration], confidence: .low, suggestions: ["Give me a health summary"])
        }
        var text = "You're averaging \(sleep.formattedValue) hours of sleep. "
        if sleep.currentValue >= 7 && sleep.currentValue <= 9 {
            text += "This is within the recommended 7-9 hour range. Well done!"
        } else if sleep.currentValue < 7 {
            text += "This is below the recommended 7-9 hours. Insufficient sleep can affect heart rate, mood, and cognitive function. Try setting a consistent bedtime."
        } else {
            text += "This is above 9 hours. While occasional long sleep is fine, consistently oversleeping might indicate an underlying issue worth discussing with your doctor."
        }

        if let rhr = findMetric(.restingHeartRate, in: metrics), sleep.currentValue < 6 && rhr.currentValue > 75 {
            text += "\n\nYour elevated resting heart rate (\(rhr.formattedValue) bpm) may be linked to insufficient sleep."
        }

        return QAResponse(answer: text, relatedMetrics: [.sleepDuration, .restingHeartRate, .heartRateVariability], confidence: .high, suggestions: ["Does sleep affect my heart rate?", "How is my heart health?"])
    }

    private func answerExercise(_ metrics: [MetricCardData]) -> QAResponse {
        let exercise = findMetric(.exerciseMinutes, in: metrics)
        let energy = findMetric(.activeEnergy, in: metrics)
        let steps = findMetric(.stepCount, in: metrics)

        var parts: [String] = []
        if let ex = exercise {
            let weeklyEstimate = ex.currentValue * 7
            parts.append("Exercise: \(ex.formattedValue) min/day (est. \(Int(weeklyEstimate)) min/week).")
            if weeklyEstimate >= 150 {
                parts.append("You're meeting the WHO recommendation of 150+ minutes of moderate activity per week!")
            } else {
                parts.append("The WHO recommends 150 minutes of moderate activity per week. You're at about \(Int(weeklyEstimate)) minutes.")
            }
        }
        if let en = energy {
            parts.append("Active energy: \(en.formattedValue) kcal/day.")
        }
        if let st = steps {
            parts.append("Steps: \(st.formattedValue)/day. \(st.currentValue >= 10000 ? "Great — hitting the 10K target!" : "Try to reach at least 7,000-10,000 steps daily.")")
        }

        if parts.isEmpty {
            parts.append("No exercise data available. Connect your Apple Watch to track activity metrics.")
        }

        return QAResponse(
            answer: parts.joined(separator: "\n\n"),
            relatedMetrics: [.exerciseMinutes, .activeEnergy, .stepCount],
            confidence: exercise != nil || steps != nil ? .high : .low,
            suggestions: ["Am I taking enough steps?", "How does exercise affect my heart?"]
        )
    }

    private func answerSteps(_ metrics: [MetricCardData]) -> QAResponse {
        guard let steps = findMetric(.stepCount, in: metrics) else {
            return QAResponse(answer: "No step count data available.", relatedMetrics: [.stepCount], confidence: .low, suggestions: ["Am I getting enough exercise?"])
        }
        var text = "You're at \(steps.formattedValue) steps today. "
        if steps.currentValue >= 10000 { text += "Excellent! You've hit the 10,000 step target." }
        else if steps.currentValue >= 7000 { text += "Good progress — you're in the healthy range of 7,000+." }
        else { text += "Try to aim for at least 7,000-10,000 steps daily for cardiovascular benefits." }

        // Check trend
        if steps.trendValues.count >= 4 {
            let recent = Array(steps.trendValues.suffix(3)).reduce(0, +) / 3
            let earlier = Array(steps.trendValues.prefix(3)).reduce(0, +) / 3
            if earlier > 0 {
                let change = ((recent - earlier) / earlier) * 100
                if abs(change) > 10 {
                    text += change > 0
                        ? "\n\nYour steps are trending up \(Int(change))% compared to earlier this week."
                        : "\n\nYour steps are down \(Int(abs(change)))% compared to earlier this week."
                }
            }
        }

        return QAResponse(answer: text, relatedMetrics: [.stepCount, .distanceWalkingRunning], confidence: .high, suggestions: ["Am I getting enough exercise?", "How active am I compared to last week?"])
    }

    private func answerWeight(_ metrics: [MetricCardData]) -> QAResponse {
        let bmi = findMetric(.bodyMassIndex, in: metrics)
        let mass = findMetric(.bodyMass, in: metrics)

        var parts: [String] = []
        if let m = mass {
            parts.append("Current body mass: \(m.formattedValue) kg.")
            if m.trendValues.count >= 4 {
                let trend = trendDirection(m.trendValues)
                if trend != "stable" { parts.append("Your weight is trending \(trend).") }
            }
        }
        if let b = bmi {
            parts.append("BMI: \(b.formattedValue).")
            if b.currentValue < 18.5 { parts.append("This is underweight. Consider consulting a nutritionist.") }
            else if b.currentValue < 25 { parts.append("This is in the healthy range.") }
            else if b.currentValue < 30 { parts.append("This is in the overweight range. Small dietary changes and increased activity can help.") }
            else { parts.append("This is in the obese range. Consider discussing a health plan with your doctor.") }
        }

        if parts.isEmpty {
            parts.append("No body mass data available.")
        }

        return QAResponse(answer: parts.joined(separator: "\n\n"), relatedMetrics: [.bodyMass, .bodyMassIndex], confidence: mass != nil || bmi != nil ? .high : .low, suggestions: ["Am I getting enough exercise?", "Give me a health summary"])
    }

    private func answerWater(_ metrics: [MetricCardData]) -> QAResponse {
        guard let water = findMetric(.waterIntake, in: metrics) else {
            return QAResponse(answer: "No water intake data available. You can log water intake in the Health app or a compatible tracker.", relatedMetrics: [.waterIntake], confidence: .low, suggestions: ["Give me a health summary"])
        }
        var text = "You're drinking about \(water.formattedValue) L of water per day. "
        if water.currentValue >= 2.0 {
            text += "This meets the general recommendation of at least 2 liters daily."
        } else {
            text += "The general recommendation is at least 2 liters (8 glasses) daily. Try to increase your intake."
        }
        return QAResponse(answer: text, relatedMetrics: [.waterIntake], confidence: .high, suggestions: ["Give me a health summary", "Am I getting enough exercise?"])
    }

    private func answerGlucose(_ metrics: [MetricCardData]) -> QAResponse {
        guard let glucose = findMetric(.bloodGlucose, in: metrics) else {
            return QAResponse(answer: "No blood glucose data available. If you use a continuous glucose monitor, make sure it syncs with HealthKit.", relatedMetrics: [.bloodGlucose], confidence: .low, suggestions: ["Give me a health summary"])
        }
        var text = "Your blood glucose is \(glucose.formattedValue) mg/dL. "
        if glucose.currentValue < 70 { text += "This is low (hypoglycemia). If you feel dizzy or shaky, consume something with sugar." }
        else if glucose.currentValue <= 100 { text += "This is in the normal fasting range." }
        else if glucose.currentValue <= 125 { text += "This is in the prediabetic range (100-125 mg/dL fasting). Consider dietary changes and discuss with your doctor." }
        else { text += "This is above 125 mg/dL which may indicate diabetes. Please consult your healthcare provider." }

        return QAResponse(answer: text, relatedMetrics: [.bloodGlucose, .bodyMassIndex], confidence: .high, suggestions: ["What's my heart health like?", "Am I at risk for diabetes?"])
    }

    private func answerOxygen(_ metrics: [MetricCardData]) -> QAResponse {
        guard let spo2 = findMetric(.oxygenSaturation, in: metrics) else {
            return QAResponse(answer: "No SpO2 data available. Apple Watch measures blood oxygen periodically.", relatedMetrics: [.oxygenSaturation], confidence: .low, suggestions: ["Give me a health summary"])
        }
        let pct = spo2.currentValue >= 1 ? spo2.currentValue : spo2.currentValue * 100
        var text = "Your blood oxygen (SpO2) is \(String(format: "%.1f", pct))%. "
        if pct >= 95 { text += "This is normal. Healthy levels are 95-100%." }
        else if pct >= 92 { text += "This is slightly below normal. If persistent, discuss with your doctor." }
        else { text += "This is low. If you're experiencing shortness of breath, seek medical attention." }

        return QAResponse(answer: text, relatedMetrics: [.oxygenSaturation, .respiratoryRate], confidence: .high, suggestions: ["How is my respiratory health?", "Give me a health summary"])
    }

    private func answerSummary(_ metrics: [MetricCardData]) -> QAResponse {
        var goodMetrics: [String] = []
        var watchMetrics: [String] = []

        for metric in metrics {
            if let range = Self.ranges[metric.type] {
                if range.contains(metric.currentValue) {
                    goodMetrics.append(metric.type.displayName)
                } else {
                    watchMetrics.append(metric.type.displayName)
                }
            }
        }

        var text = "Health Summary (\(metrics.count) metrics tracked)\n\n"
        if !goodMetrics.isEmpty {
            text += "In normal range: \(goodMetrics.joined(separator: ", "))\n\n"
        }
        if !watchMetrics.isEmpty {
            text += "Needs attention: \(watchMetrics.joined(separator: ", "))\n\n"
        }
        if watchMetrics.isEmpty {
            text += "All tracked metrics look good! Keep up your healthy habits."
        } else {
            text += "Focus on the metrics that need attention. Small lifestyle changes can make a big difference."
        }

        return QAResponse(
            answer: text,
            relatedMetrics: metrics.map(\.type),
            confidence: metrics.count >= 3 ? .high : .medium,
            suggestions: ["How is my heart health?", "Am I getting enough sleep?", "Am I getting enough exercise?"]
        )
    }

    private func answerBestWorst(_ metrics: [MetricCardData]) -> QAResponse {
        var bestImprovement: (HealthMetricType, Double)? = nil
        var worstDecline: (HealthMetricType, Double)? = nil

        for metric in metrics where metric.trendValues.count >= 4 {
            let half = metric.trendValues.count / 2
            let first = Array(metric.trendValues.prefix(half))
            let second = Array(metric.trendValues.suffix(half))
            let firstAvg = first.reduce(0, +) / Double(first.count)
            let secondAvg = second.reduce(0, +) / Double(second.count)
            guard firstAvg != 0 else { continue }
            let change = ((secondAvg - firstAvg) / abs(firstAvg)) * 100

            if bestImprovement == nil || change > bestImprovement!.1 {
                bestImprovement = (metric.type, change)
            }
            if worstDecline == nil || change < worstDecline!.1 {
                worstDecline = (metric.type, change)
            }
        }

        var text = ""
        if let best = bestImprovement {
            text += "Most improved: \(best.0.displayName) (up \(String(format: "%.1f", best.1))%)\n"
        }
        if let worst = worstDecline, worst.1 < -5 {
            text += "Biggest decline: \(worst.0.displayName) (down \(String(format: "%.1f", abs(worst.1)))%)"
        }
        if text.isEmpty { text = "Not enough trend data to identify best/worst metrics yet." }

        return QAResponse(answer: text, relatedMetrics: [bestImprovement?.0, worstDecline?.0].compactMap { $0 }, confidence: .medium, suggestions: ["Give me a health summary", "How active am I compared to last week?"])
    }

    private func answerTrends(_ metrics: [MetricCardData]) -> QAResponse {
        var parts: [String] = []
        for metric in metrics where metric.trendValues.count >= 4 {
            let dir = trendDirection(metric.trendValues)
            if dir != "stable" {
                parts.append("\(metric.type.displayName): \(dir)")
            }
        }

        let text = parts.isEmpty
            ? "All your metrics are holding steady this week."
            : "Trend changes this week:\n\n" + parts.joined(separator: "\n")

        return QAResponse(answer: text, relatedMetrics: metrics.map(\.type), confidence: .medium, suggestions: ["What's my best metric?", "Give me a health summary"])
    }

    private func answerCorrelations(_ metrics: [MetricCardData]) -> QAResponse {
        let text = """
        Based on common health patterns:

        - Poor sleep often correlates with higher resting heart rate
        - More steps/exercise tends to improve HRV and lower resting HR
        - High stress (low HRV) can affect blood pressure and sleep quality
        - Regular exercise improves blood glucose regulation

        Use the Correlations tab to explore specific relationships between your metrics with actual data.
        """
        return QAResponse(answer: text, relatedMetrics: [.heartRate, .sleepDuration, .stepCount, .heartRateVariability], confidence: .medium, suggestions: ["How is my sleep?", "How is my heart health?"])
    }

    // MARK: - Helpers

    private func findMetric(_ type: HealthMetricType, in metrics: [MetricCardData]) -> MetricCardData? {
        metrics.first(where: { $0.type == type })
    }

    private func inRange(_ value: Double, _ range: ClosedRange<Double>) -> String {
        range.contains(value) ? "Normal" : "Outside normal range"
    }

    private func trendDirection(_ values: [Double]) -> String {
        guard values.count >= 4 else { return "stable" }
        let half = values.count / 2
        let firstAvg = Array(values.prefix(half)).reduce(0, +) / Double(half)
        let secondAvg = Array(values.suffix(half)).reduce(0, +) / Double(half)
        guard firstAvg != 0 else { return "stable" }
        let change = ((secondAvg - firstAvg) / abs(firstAvg)) * 100
        if change > 10 { return "trending up (\(Int(change))%)" }
        if change < -10 { return "trending down (\(Int(abs(change)))%)" }
        return "stable"
    }
}
