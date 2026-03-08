import Foundation

// MARK: - Smart Alert

struct SmartAlert: Identifiable, Sendable {
    let id = UUID()
    let title: String
    let message: String
    let severity: AlertSeverity
    let category: HealthMetricCategory
    let actionable: String
    let relatedMetrics: [HealthMetricType]
    let timestamp: Date = Date()
}

enum AlertSeverity: Int, Comparable, Sendable, CaseIterable {
    case info = 0
    case warning = 1
    case critical = 2

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: String {
        switch self {
        case .info: "Info"
        case .warning: "Warning"
        case .critical: "Critical"
        }
    }

    var iconName: String {
        switch self {
        case .info: "info.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .critical: "xmark.octagon.fill"
        }
    }
}

// MARK: - Smart Alert Engine

struct SmartAlertEngine: Sendable {

    func generateAlerts(from metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        alerts.append(contentsOf: checkHeartMetrics(metrics))
        alerts.append(contentsOf: checkActivityMetrics(metrics))
        alerts.append(contentsOf: checkSleepMetrics(metrics))
        alerts.append(contentsOf: checkRespiratoryMetrics(metrics))
        alerts.append(contentsOf: checkMetabolicMetrics(metrics))
        alerts.append(contentsOf: checkMobilityMetrics(metrics))
        alerts.append(contentsOf: checkAchievements(metrics))

        return alerts.sorted { $0.severity > $1.severity }
    }

    // MARK: - Heart

    private func checkHeartMetrics(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let rhr = find(.restingHeartRate, in: metrics) {
            let trend = trendChange(rhr.trendValues)
            if rhr.currentValue > 80 {
                alerts.append(SmartAlert(
                    title: "Elevated Resting Heart Rate",
                    message: "Your resting heart rate is \(rhr.formattedValue) bpm, above the ideal range of 50-80 bpm.\(trend > 5 ? " It's been trending up \(Int(trend))% recently." : "")",
                    severity: rhr.currentValue > 100 ? .critical : .warning,
                    category: .heart,
                    actionable: "Regular aerobic exercise (walking, swimming) can lower resting heart rate over weeks. If persistently high, consult your doctor.",
                    relatedMetrics: [.restingHeartRate]
                ))
            }

            if let sleep = find(.sleepDuration, in: metrics), sleep.currentValue < 6 && rhr.currentValue > 75 {
                alerts.append(SmartAlert(
                    title: "Sleep Affecting Heart Rate",
                    message: "Your resting heart rate (\(rhr.formattedValue) bpm) is elevated, which may be linked to insufficient sleep (\(sleep.formattedValue) hrs). Poor sleep increases cardiovascular strain.",
                    severity: .warning,
                    category: .heart,
                    actionable: "Prioritize 7-9 hours of sleep. Consistent bedtimes and limiting screens before bed can help.",
                    relatedMetrics: [.restingHeartRate, .sleepDuration]
                ))
            }
        }

        if let hrv = find(.heartRateVariability, in: metrics) {
            let trend = trendChange(hrv.trendValues)
            if hrv.currentValue < 20 {
                alerts.append(SmartAlert(
                    title: "Low Heart Rate Variability",
                    message: "Your HRV is \(hrv.formattedValue) ms, which is low and suggests high stress or poor recovery.",
                    severity: .warning,
                    category: .heart,
                    actionable: "Try deep breathing exercises, meditation, or yoga. Ensure adequate sleep and reduce caffeine.",
                    relatedMetrics: [.heartRateVariability]
                ))
            } else if trend > 10 {
                alerts.append(SmartAlert(
                    title: "HRV Improving",
                    message: "Your HRV has improved by \(Int(trend))% recently. This indicates better stress management and recovery.",
                    severity: .info,
                    category: .heart,
                    actionable: "Keep up whatever you're doing - your body is recovering well!",
                    relatedMetrics: [.heartRateVariability]
                ))
            }
        }

        if let bps = find(.bloodPressureSystolic, in: metrics), bps.currentValue >= 140 {
            alerts.append(SmartAlert(
                title: "High Blood Pressure Reading",
                message: "Your systolic blood pressure is \(bps.formattedValue) mmHg. Readings consistently above 140 mmHg may indicate hypertension.",
                severity: .critical,
                category: .heart,
                actionable: "Reduce sodium intake, increase potassium-rich foods, exercise regularly. Schedule a check-up with your doctor.",
                relatedMetrics: [.bloodPressureSystolic, .bloodPressureDiastolic]
            ))
        }

        return alerts
    }

    // MARK: - Activity

    private func checkActivityMetrics(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let steps = find(.stepCount, in: metrics) {
            let trend = trendChange(steps.trendValues)
            if steps.currentValue < 4000 {
                alerts.append(SmartAlert(
                    title: "Low Activity Level",
                    message: "You're averaging \(steps.formattedValue) steps/day, well below the recommended 7,000-10,000.",
                    severity: .warning,
                    category: .activity,
                    actionable: "Start with short walks. Even 10 extra minutes of walking daily makes a meaningful difference.",
                    relatedMetrics: [.stepCount]
                ))
            }

            if trend < -30 {
                let activeEnergy = find(.activeEnergy, in: metrics)
                let energyStable = activeEnergy != nil && abs(trendChange(activeEnergy!.trendValues)) < 15
                alerts.append(SmartAlert(
                    title: "Step Count Dropped \(Int(abs(trend)))%",
                    message: energyStable
                        ? "Your steps dropped but active energy stayed stable - you may be doing more intense, shorter workouts."
                        : "Your daily steps have decreased significantly this week.",
                    severity: .info,
                    category: .activity,
                    actionable: energyStable
                        ? "Mix of exercise types is healthy! Consider adding a daily walk for cardiovascular variety."
                        : "Try to maintain consistency in your activity levels. Small daily walks add up.",
                    relatedMetrics: [.stepCount, .activeEnergy]
                ))
            }
        }

        return alerts
    }

    // MARK: - Sleep

    private func checkSleepMetrics(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let sleep = find(.sleepDuration, in: metrics) {
            if sleep.currentValue < 6 {
                alerts.append(SmartAlert(
                    title: "Insufficient Sleep",
                    message: "You're averaging \(sleep.formattedValue) hours of sleep. This is below the recommended 7-9 hours and can affect cognition, mood, and heart health.",
                    severity: .warning,
                    category: .sleep,
                    actionable: "Set a consistent bedtime, limit caffeine after 2 PM, and create a dark, quiet sleep environment.",
                    relatedMetrics: [.sleepDuration]
                ))
            }

            // Variability in sleep
            if sleep.trendValues.count >= 5 {
                let min = sleep.trendValues.min() ?? 0
                let max = sleep.trendValues.max() ?? 0
                if max - min > 3 {
                    alerts.append(SmartAlert(
                        title: "Irregular Sleep Pattern",
                        message: "Your sleep duration varies widely (\(String(format: "%.1f", min)) to \(String(format: "%.1f", max)) hrs). Inconsistent sleep can be as harmful as insufficient sleep.",
                        severity: .info,
                        category: .sleep,
                        actionable: "Try to go to bed and wake up at the same time every day, even on weekends.",
                        relatedMetrics: [.sleepDuration]
                    ))
                }
            }
        }

        return alerts
    }

    // MARK: - Respiratory

    private func checkRespiratoryMetrics(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let spo2 = find(.oxygenSaturation, in: metrics) {
            let value = spo2.currentValue >= 1 ? spo2.currentValue : spo2.currentValue * 100
            if value < 94 {
                alerts.append(SmartAlert(
                    title: "Low Blood Oxygen",
                    message: "SpO2 readings of \(String(format: "%.1f", value))% are below the normal threshold of 95%. This has been detected recently.",
                    severity: .critical,
                    category: .respiratory,
                    actionable: "If you experience shortness of breath, dizziness, or chest pain, seek medical attention immediately.",
                    relatedMetrics: [.oxygenSaturation]
                ))
            } else if value < 96 {
                alerts.append(SmartAlert(
                    title: "SpO2 Near Lower Threshold",
                    message: "Your SpO2 of \(String(format: "%.1f", value))% is close to the lower normal limit. Monitor this closely.",
                    severity: .info,
                    category: .respiratory,
                    actionable: "Deep breathing exercises can help. If readings stay low, mention it at your next doctor visit.",
                    relatedMetrics: [.oxygenSaturation]
                ))
            }
        }

        if let envNoise = find(.environmentalAudioExposure, in: metrics) {
            if envNoise.currentValue > 85 {
                alerts.append(SmartAlert(
                    title: "High Environmental Noise",
                    message: "Your average environmental noise level is \(envNoise.formattedValue) dB. Prolonged exposure above 85 dB can cause hearing damage.",
                    severity: .warning,
                    category: .hearing,
                    actionable: "Use hearing protection in noisy environments. Consider noise-cancelling headphones.",
                    relatedMetrics: [.environmentalAudioExposure]
                ))
            }
        }

        return alerts
    }

    // MARK: - Metabolic

    private func checkMetabolicMetrics(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let glucose = find(.bloodGlucose, in: metrics) {
            if glucose.currentValue > 125 {
                alerts.append(SmartAlert(
                    title: "Elevated Blood Glucose",
                    message: "Your blood glucose of \(glucose.formattedValue) mg/dL is above the normal fasting range. Consistently elevated levels may indicate prediabetes.",
                    severity: .critical,
                    category: .metabolic,
                    actionable: "Reduce refined sugars and processed carbs. Increase fiber and whole grains. Discuss with your doctor.",
                    relatedMetrics: [.bloodGlucose]
                ))
            }

            // Glucose variability
            if glucose.trendValues.count >= 5 {
                let min = glucose.trendValues.min() ?? 0
                let max = glucose.trendValues.max() ?? 0
                if max - min > 60 {
                    alerts.append(SmartAlert(
                        title: "High Glucose Variability",
                        message: "Your blood glucose readings show wide variation (\(Int(min))-\(Int(max)) mg/dL). Large swings can indicate insulin resistance.",
                        severity: .warning,
                        category: .metabolic,
                        actionable: "Log your meals to identify which foods cause spikes. Eat balanced meals with protein and fiber.",
                        relatedMetrics: [.bloodGlucose]
                    ))
                }
            }
        }

        if let bmi = find(.bodyMassIndex, in: metrics), bmi.currentValue >= 30 {
            let trend = trendChange(bmi.trendValues)
            alerts.append(SmartAlert(
                title: "BMI in Obese Range",
                message: "Your BMI of \(bmi.formattedValue) is in the obese range (30+).\(trend > 0 ? " It's still trending upward." : "")",
                severity: .warning,
                category: .metabolic,
                actionable: "Consult your doctor about a personalized plan. Focus on sustainable dietary changes and gradual exercise increase.",
                relatedMetrics: [.bodyMassIndex, .bodyMass]
            ))
        }

        return alerts
    }

    // MARK: - Mobility

    private func checkMobilityMetrics(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let asymmetry = find(.walkingAsymmetryPercentage, in: metrics) {
            let pct = asymmetry.currentValue >= 1 ? asymmetry.currentValue : asymmetry.currentValue * 100
            if pct > 15 {
                alerts.append(SmartAlert(
                    title: "Walking Asymmetry Detected",
                    message: "Your walking asymmetry of \(String(format: "%.1f", pct))% is elevated. Normal is under 10%.",
                    severity: .warning,
                    category: .mobility,
                    actionable: "This could indicate muscle imbalance or injury. Consider physical therapy evaluation.",
                    relatedMetrics: [.walkingAsymmetryPercentage]
                ))
            }
        }

        if let speed = find(.walkingSpeed, in: metrics) {
            let trend = trendChange(speed.trendValues)
            if speed.currentValue < 0.8 {
                alerts.append(SmartAlert(
                    title: "Low Walking Speed",
                    message: "Walking speed of \(speed.formattedValue) m/s is below the healthy threshold. Gait speed is a key indicator of overall health.",
                    severity: .info,
                    category: .mobility,
                    actionable: "Regular walking practice, balance exercises, and strength training can improve gait speed.",
                    relatedMetrics: [.walkingSpeed]
                ))
            } else if trend < -15 {
                alerts.append(SmartAlert(
                    title: "Walking Speed Declining",
                    message: "Your walking speed has decreased by \(Int(abs(trend)))% recently.",
                    severity: .info,
                    category: .mobility,
                    actionable: "If this isn't due to injury or illness, consider leg-strengthening exercises.",
                    relatedMetrics: [.walkingSpeed]
                ))
            }
        }

        return alerts
    }

    // MARK: - Achievements

    private func checkAchievements(_ metrics: [MetricCardData]) -> [SmartAlert] {
        var alerts: [SmartAlert] = []

        if let steps = find(.stepCount, in: metrics), steps.currentValue >= 10000 {
            alerts.append(SmartAlert(
                title: "10K Steps Achieved!",
                message: "You've hit the 10,000 step target today. Consistent activity is key to long-term health.",
                severity: .info,
                category: .activity,
                actionable: "Keep it up! Try to maintain this level most days of the week.",
                relatedMetrics: [.stepCount]
            ))
        }

        if let exercise = find(.exerciseMinutes, in: metrics), exercise.currentValue >= 30 {
            let weekEstimate = exercise.currentValue * 7
            if weekEstimate >= 150 {
                alerts.append(SmartAlert(
                    title: "Exercise Goal Met!",
                    message: "You're on track for \(Int(weekEstimate))+ minutes of exercise this week, exceeding the WHO 150-minute recommendation.",
                    severity: .info,
                    category: .activity,
                    actionable: "Excellent! Mix cardio and strength training for optimal benefits.",
                    relatedMetrics: [.exerciseMinutes]
                ))
            }
        }

        if let sleep = find(.sleepDuration, in: metrics), sleep.currentValue >= 7 && sleep.currentValue <= 9 {
            alerts.append(SmartAlert(
                title: "Healthy Sleep Duration",
                message: "You're getting \(sleep.formattedValue) hours of sleep, right in the optimal 7-9 hour range.",
                severity: .info,
                category: .sleep,
                actionable: "Great sleep habits! Consistency is just as important as duration.",
                relatedMetrics: [.sleepDuration]
            ))
        }

        return alerts
    }

    // MARK: - Helpers

    private func find(_ type: HealthMetricType, in metrics: [MetricCardData]) -> MetricCardData? {
        metrics.first(where: { $0.type == type })
    }

    private func trendChange(_ values: [Double]) -> Double {
        guard values.count >= 4 else { return 0 }
        let half = values.count / 2
        let firstAvg = Array(values.prefix(half)).reduce(0, +) / Double(half)
        let secondAvg = Array(values.suffix(half)).reduce(0, +) / Double(half)
        guard firstAvg != 0 else { return 0 }
        return ((secondAvg - firstAvg) / abs(firstAvg)) * 100
    }
}
