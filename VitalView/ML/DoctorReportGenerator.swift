import UIKit
import PDFKit

// MARK: - Doctor Report Generator

@Observable
final class DoctorReportGenerator {
    var isGenerating = false
    var generatedPDFData: Data?

    func generateReport(
        metrics: [MetricCardData],
        riskAssessments: [RiskAssessment] = [],
        anomalies: [Anomaly] = []
    ) async -> Data {
        isGenerating = true
        defer { isGenerating = false }

        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        let margin: CGFloat = 50
        let contentWidth = pageWidth - margin * 2

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        )

        let data = renderer.pdfData { context in
            var yOffset: CGFloat = 0

            func newPage() {
                context.beginPage()
                yOffset = margin
            }

            func checkPageBreak(_ needed: CGFloat) {
                if yOffset + needed > pageHeight - margin {
                    newPage()
                }
            }

            func drawSeparator() {
                checkPageBreak(20)
                let path = UIBezierPath()
                path.move(to: CGPoint(x: margin, y: yOffset))
                path.addLine(to: CGPoint(x: pageWidth - margin, y: yOffset))
                UIColor.systemGray4.setStroke()
                path.lineWidth = 0.5
                path.stroke()
                yOffset += 15
            }

            func drawText(_ text: String, font: UIFont, color: UIColor = .label, maxWidth: CGFloat = 0) {
                let width = maxWidth > 0 ? maxWidth : contentWidth
                let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                let size = (text as NSString).boundingRect(
                    with: CGSize(width: width, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin],
                    attributes: attrs,
                    context: nil
                )
                checkPageBreak(size.height + 5)
                (text as NSString).draw(
                    in: CGRect(x: margin, y: yOffset, width: width, height: size.height),
                    withAttributes: attrs
                )
                yOffset += size.height + 5
            }

            func drawTextAt(_ text: String, x: CGFloat, font: UIFont, color: UIColor = .label) {
                let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                (text as NSString).draw(at: CGPoint(x: x, y: yOffset), withAttributes: attrs)
            }

            // PAGE 1: Header
            newPage()

            drawText("HEALTH SUMMARY REPORT", font: .systemFont(ofSize: 24, weight: .bold), color: .systemBlue)
            drawText("VitalView - Personal Health Dashboard", font: .systemFont(ofSize: 12), color: .secondaryLabel)
            yOffset += 5
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .long
            drawText("Generated: \(dateFormatter.string(from: Date()))", font: .systemFont(ofSize: 10), color: .secondaryLabel)
            drawText("Report Period: Last 7 Days", font: .systemFont(ofSize: 10), color: .secondaryLabel)
            yOffset += 5
            drawSeparator()

            // Disclaimer
            drawText(
                "DISCLAIMER: This report is generated from personal health device data and is intended for informational purposes only. It does not constitute medical advice, diagnosis, or treatment. Always consult a qualified healthcare provider.",
                font: .italicSystemFont(ofSize: 8),
                color: .secondaryLabel
            )
            yOffset += 10
            drawSeparator()

            // SECTION: Vital Signs Overview
            drawText("VITAL SIGNS OVERVIEW", font: .systemFont(ofSize: 16, weight: .bold))
            yOffset += 5

            let categories: [(String, [HealthMetricCategory])] = [
                ("Cardiovascular", [.heart]),
                ("Activity & Fitness", [.activity]),
                ("Body & Metabolic", [.metabolic]),
                ("Respiratory", [.respiratory]),
                ("Sleep", [.sleep]),
                ("Hearing", [.hearing]),
                ("Mobility", [.mobility]),
            ]

            for (sectionTitle, cats) in categories {
                let sectionMetrics = metrics.filter { cats.contains($0.type.category) }
                guard !sectionMetrics.isEmpty else { continue }

                checkPageBreak(40)
                drawText(sectionTitle, font: .systemFont(ofSize: 12, weight: .semibold), color: .systemBlue)

                // Table header
                let col1: CGFloat = margin
                let col2: CGFloat = margin + 180
                let col3: CGFloat = margin + 300
                let col4: CGFloat = margin + 400

                yOffset += 2
                drawTextAt("Metric", x: col1, font: .systemFont(ofSize: 9, weight: .bold))
                drawTextAt("Current", x: col2, font: .systemFont(ofSize: 9, weight: .bold))
                drawTextAt("Trend (7d)", x: col3, font: .systemFont(ofSize: 9, weight: .bold))
                drawTextAt("Status", x: col4, font: .systemFont(ofSize: 9, weight: .bold))
                yOffset += 14

                for metric in sectionMetrics {
                    checkPageBreak(18)

                    drawTextAt(metric.type.displayName, x: col1, font: .systemFont(ofSize: 9))
                    drawTextAt("\(metric.formattedValue) \(metric.type.unitLabel)", x: col2, font: .systemFont(ofSize: 9))

                    // Trend
                    let trend = computeTrend(metric.trendValues)
                    let trendStr = trend > 5 ? "Increasing" : trend < -5 ? "Decreasing" : "Stable"
                    let trendColor: UIColor = trend > 5 ? .systemOrange : trend < -5 ? .systemBlue : .systemGreen
                    drawTextAt(trendStr, x: col3, font: .systemFont(ofSize: 9), color: trendColor)

                    // Status
                    let status = assessStatus(for: metric)
                    let statusColor: UIColor = status == "Normal" ? .systemGreen : status == "Watch" ? .systemOrange : .systemRed
                    drawTextAt(status, x: col4, font: .systemFont(ofSize: 9, weight: .medium), color: statusColor)

                    yOffset += 16
                }

                yOffset += 8
            }

            drawSeparator()

            // SECTION: Risk Assessments
            if !riskAssessments.isEmpty {
                drawText("HEALTH RISK ASSESSMENT", font: .systemFont(ofSize: 16, weight: .bold))
                yOffset += 5

                for assessment in riskAssessments {
                    checkPageBreak(60)
                    let riskColor: UIColor = switch assessment.riskLevel {
                    case .high: .systemRed
                    case .elevated: .systemOrange
                    case .moderate: .systemYellow
                    case .low: .systemGreen
                    }
                    drawTextAt(assessment.condition.rawValue, x: margin, font: .systemFont(ofSize: 11, weight: .semibold))
                    drawTextAt(assessment.riskLevel.label, x: margin + 300, font: .systemFont(ofSize: 11, weight: .bold), color: riskColor)
                    yOffset += 16

                    for factor in assessment.factors.prefix(3) {
                        checkPageBreak(16)
                        let icon = factor.isOutOfRange ? "!" : "-"
                        drawTextAt("\(icon) \(factor.description): \(factor.currentValue) (Normal: \(factor.normalRange))", x: margin + 15, font: .systemFont(ofSize: 8), color: factor.isOutOfRange ? .systemOrange : .secondaryLabel)
                        yOffset += 14
                    }

                    if !assessment.recommendedTests.isEmpty {
                        checkPageBreak(16)
                        let testNames = assessment.recommendedTests.map(\.name).joined(separator: ", ")
                        drawTextAt("Suggested tests: \(testNames)", x: margin + 15, font: .systemFont(ofSize: 8, weight: .medium), color: .systemBlue)
                        yOffset += 14
                    }

                    yOffset += 8
                }

                drawSeparator()
            }

            // SECTION: Anomalies
            if !anomalies.isEmpty {
                drawText("DETECTED ANOMALIES", font: .systemFont(ofSize: 16, weight: .bold))
                yOffset += 5

                for anomaly in anomalies.prefix(10) {
                    checkPageBreak(30)
                    let severityColor: UIColor = switch anomaly.severity {
                    case .severe: .systemRed
                    case .moderate: .systemOrange
                    case .mild: .systemYellow
                    }
                    drawTextAt("[\(anomaly.severity.label)]", x: margin, font: .systemFont(ofSize: 9, weight: .bold), color: severityColor)
                    drawTextAt(anomaly.description, x: margin + 70, font: .systemFont(ofSize: 9))
                    yOffset += 16
                }

                drawSeparator()
            }

            // SECTION: Recommendations
            drawText("GENERAL RECOMMENDATIONS", font: .systemFont(ofSize: 16, weight: .bold))
            yOffset += 5

            let recommendations = generateRecommendations(metrics: metrics)
            for rec in recommendations {
                checkPageBreak(20)
                drawText("- \(rec)", font: .systemFont(ofSize: 9))
            }

            yOffset += 15
            drawSeparator()

            // Footer
            drawText(
                "This report was auto-generated by VitalView on \(dateFormatter.string(from: Date())). Data sourced from Apple HealthKit. For medical concerns, please consult your healthcare provider.",
                font: .italicSystemFont(ofSize: 7),
                color: .tertiaryLabel
            )
        }

        generatedPDFData = data
        return data
    }

    // MARK: - Helpers

    private func computeTrend(_ values: [Double]) -> Double {
        guard values.count >= 4 else { return 0 }
        let half = values.count / 2
        let firstHalf = Array(values.prefix(half))
        let secondHalf = Array(values.suffix(half))
        let firstAvg = firstHalf.reduce(0, +) / Double(firstHalf.count)
        let secondAvg = secondHalf.reduce(0, +) / Double(secondHalf.count)
        guard firstAvg != 0 else { return 0 }
        return ((secondAvg - firstAvg) / abs(firstAvg)) * 100
    }

    private func assessStatus(for metric: MetricCardData) -> String {
        let val = metric.currentValue
        switch metric.type {
        case .heartRate:
            return (60...100).contains(val) ? "Normal" : "Watch"
        case .restingHeartRate:
            return (50...80).contains(val) ? "Normal" : "Watch"
        case .oxygenSaturation:
            return val >= 0.95 ? "Normal" : val >= 0.92 ? "Watch" : "Alert"
        case .bloodGlucose:
            return (70...140).contains(val) ? "Normal" : "Watch"
        case .bloodPressureSystolic:
            return val < 120 ? "Normal" : val < 140 ? "Watch" : "Alert"
        case .bloodPressureDiastolic:
            return val < 80 ? "Normal" : val < 90 ? "Watch" : "Alert"
        case .respiratoryRate:
            return (12...20).contains(val) ? "Normal" : "Watch"
        case .bodyMassIndex:
            return (18.5...25).contains(val) ? "Normal" : val < 30 ? "Watch" : "Alert"
        case .bodyTemperature:
            return (36.1...37.2).contains(val) ? "Normal" : "Watch"
        default:
            return "Normal"
        }
    }

    private func generateRecommendations(metrics: [MetricCardData]) -> [String] {
        var recs: [String] = []

        if let steps = metrics.first(where: { $0.type == .stepCount }) {
            if steps.currentValue < 7000 {
                recs.append("Consider increasing daily steps to at least 7,000-10,000 for cardiovascular health.")
            }
        }

        if let hr = metrics.first(where: { $0.type == .restingHeartRate }) {
            if hr.currentValue > 80 {
                recs.append("Your resting heart rate is elevated. Regular aerobic exercise can help lower it over time.")
            }
        }

        if let sleep = metrics.first(where: { $0.type == .sleepDuration }) {
            if sleep.currentValue < 7 {
                recs.append("Aim for 7-9 hours of sleep per night. Consistent sleep schedules improve sleep quality.")
            }
        }

        if let water = metrics.first(where: { $0.type == .waterIntake }) {
            if water.currentValue < 2.0 {
                recs.append("Increase daily water intake to at least 2 liters for optimal hydration.")
            }
        }

        if let spo2 = metrics.first(where: { $0.type == .oxygenSaturation }) {
            if spo2.currentValue < 0.95 {
                recs.append("SpO2 readings below 95% warrant discussion with your healthcare provider.")
            }
        }

        if recs.isEmpty {
            recs.append("Continue maintaining your current healthy lifestyle habits.")
            recs.append("Regular check-ups with your healthcare provider are recommended annually.")
        }

        recs.append("Share this report with your doctor at your next visit for personalized guidance.")
        return recs
    }
}
