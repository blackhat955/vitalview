import SwiftUI

struct RiskAssessmentView: View {
    @State private var viewModel = RiskAssessmentViewModel()
    @State private var expandedCondition: ChronicCondition?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection

                if viewModel.isLoading {
                    ProgressView("Analyzing health risk factors...")
                        .padding(.top, 40)
                } else if viewModel.assessments.isEmpty {
                    ContentUnavailableView(
                        "No Risk Data",
                        systemImage: "shield.checkered",
                        description: Text("Connect health data to receive personalized risk assessments.")
                    )
                } else {
                    disclaimerBanner
                    riskSummary
                    assessmentsList
                }
            }
            .padding()
        }
        .task {
            await viewModel.loadAssessments()
        }
        .refreshable {
            await viewModel.loadAssessments()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Health Risk Assessment")
                    .font(.title2.bold())
                Text("Based on your recent 30-day health data")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "shield.checkered")
                .font(.largeTitle)
                .foregroundStyle(.blue.gradient)
        }
    }

    // MARK: - Disclaimer

    private var disclaimerBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(.blue)
            Text("This is not medical advice. Risk assessments are estimates based on your health data trends. Always consult your doctor for diagnosis.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(.regularMaterial, in: .rect(cornerRadius: 10))
    }

    // MARK: - Risk Summary

    private var riskSummary: some View {
        let elevated = viewModel.assessments.filter { $0.riskLevel >= .elevated }
        let moderate = viewModel.assessments.filter { $0.riskLevel == .moderate }

        return HStack(spacing: 12) {
            SummaryPill(count: elevated.count, label: "Elevated", color: .red)
            SummaryPill(count: moderate.count, label: "Moderate", color: .orange)
            SummaryPill(count: viewModel.assessments.count - elevated.count - moderate.count, label: "Low", color: .green)
        }
    }

    // MARK: - Assessments List

    private var assessmentsList: some View {
        VStack(spacing: 12) {
            ForEach(viewModel.assessments) { assessment in
                RiskAssessmentCard(
                    assessment: assessment,
                    isExpanded: expandedCondition == assessment.condition
                ) {
                    withAnimation(.spring(duration: 0.3)) {
                        expandedCondition = expandedCondition == assessment.condition ? nil : assessment.condition
                    }
                }
            }
        }
    }
}

// MARK: - Summary Pill

private struct SummaryPill: View {
    let count: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
    }
}

// MARK: - Risk Assessment Card

struct RiskAssessmentCard: View {
    let assessment: RiskAssessment
    let isExpanded: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            Button(action: onTap) {
                HStack(spacing: 12) {
                    Image(systemName: assessment.condition.iconName)
                        .font(.title2)
                        .foregroundStyle(riskColor)
                        .frame(width: 44, height: 44)
                        .background(riskColor.opacity(0.15), in: Circle())

                    VStack(alignment: .leading, spacing: 4) {
                        Text(assessment.condition.rawValue)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(assessment.condition.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(isExpanded ? nil : 1)
                    }

                    Spacer()

                    VStack(spacing: 4) {
                        Text(assessment.riskLevel.label)
                            .font(.caption.bold())
                            .foregroundStyle(riskColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(riskColor.opacity(0.15), in: Capsule())

                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(16)

            if isExpanded {
                Divider().padding(.horizontal)

                VStack(alignment: .leading, spacing: 16) {
                    // Risk Factors
                    if !assessment.factors.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Risk Factors")
                                .font(.subheadline.bold())
                            ForEach(assessment.factors) { factor in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: factor.isOutOfRange ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                                        .foregroundStyle(factor.isOutOfRange ? .orange : .green)
                                        .font(.caption)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(factor.description)
                                            .font(.caption)
                                        HStack {
                                            Text("Current: \(factor.currentValue)")
                                                .font(.caption2).bold()
                                            Text("Normal: \(factor.normalRange)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Recommended Tests
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Recommended Tests")
                            .font(.subheadline.bold())
                        ForEach(assessment.recommendedTests) { test in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: urgencyIcon(test.urgency))
                                    .foregroundStyle(urgencyColor(test.urgency))
                                    .font(.caption)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(test.name).font(.caption.bold())
                                        Text(test.urgency.rawValue)
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(urgencyColor(test.urgency).opacity(0.15), in: Capsule())
                                    }
                                    Text(test.description)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text("Frequency: \(test.frequency)")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }

                    // Prevention Tips
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Prevention Tips")
                            .font(.subheadline.bold())
                        ForEach(Array(assessment.preventionTips.enumerated()), id: \.offset) { _, tip in
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "leaf.fill")
                                    .foregroundStyle(.green)
                                    .font(.caption2)
                                Text(tip)
                                    .font(.caption)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(riskColor.opacity(0.2), lineWidth: 1)
        )
    }

    private var riskColor: Color {
        switch assessment.riskLevel {
        case .high: .red
        case .elevated: .orange
        case .moderate: .yellow
        case .low: .green
        }
    }

    private func urgencyIcon(_ urgency: RecommendedTest.Urgency) -> String {
        switch urgency {
        case .urgent: "exclamationmark.triangle.fill"
        case .soon: "clock.fill"
        case .routine: "calendar"
        }
    }

    private func urgencyColor(_ urgency: RecommendedTest.Urgency) -> Color {
        switch urgency {
        case .urgent: .red
        case .soon: .orange
        case .routine: .blue
        }
    }
}
