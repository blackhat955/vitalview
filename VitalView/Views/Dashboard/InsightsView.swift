import SwiftUI

struct InsightsView: View {
    @State private var viewModel = InsightsViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection

                if viewModel.isLoading {
                    ProgressView("Analyzing your health data...")
                        .padding(.top, 40)
                } else if viewModel.insights.isEmpty {
                    ContentUnavailableView(
                        "No Insights Yet",
                        systemImage: "brain.head.profile.fill",
                        description: Text("Insights will appear as more health data is collected.")
                    )
                    .padding(.top, 40)
                } else {
                    insightsSection
                    correlationsSection
                }
            }
            .padding()
        }
        .task {
            await viewModel.loadInsights()
        }
        .refreshable {
            await viewModel.loadInsights()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("AI Insights")
                    .font(.title2.bold())
                Text("On-device analysis of your health patterns")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "brain.head.profile.fill")
                .font(.largeTitle)
                .foregroundStyle(.purple.gradient)
        }
    }

    // MARK: - Insights

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Findings")
                .font(.headline)
                .foregroundStyle(.secondary)

            ForEach(viewModel.insights) { insight in
                InsightCardView(insight: insight)
            }
        }
    }

    // MARK: - Correlations

    private var correlationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Correlations")
                .font(.headline)
                .foregroundStyle(.secondary)

            ForEach(viewModel.correlations) { correlation in
                CorrelationCardView(correlation: correlation)
            }
        }
    }
}

// MARK: - Insight Card

struct InsightCardView: View {
    let insight: HealthInsight

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: insight.category.iconName)
                .font(.title2)
                .foregroundStyle(severityColor)
                .frame(width: 40, height: 40)
                .background(severityColor.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(insight.title)
                        .font(.subheadline.bold())
                    Spacer()
                    Text(insight.category.rawValue)
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(severityColor.opacity(0.15), in: Capsule())
                }

                Text(insight.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    ForEach(insight.relatedMetrics, id: \.self) { metric in
                        Label(metric.displayName, systemImage: metric.iconName)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
    }

    private var severityColor: Color {
        switch insight.severity {
        case .critical: .red
        case .warning: .orange
        case .info: .blue
        }
    }
}

// MARK: - Correlation Card

struct CorrelationCardView: View {
    let correlation: CorrelationResult

    var body: some View {
        HStack(spacing: 12) {
            // Visual indicator
            ZStack {
                Circle()
                    .stroke(strengthColor.opacity(0.3), lineWidth: 3)
                    .frame(width: 44, height: 44)
                Circle()
                    .trim(from: 0, to: CGFloat(abs(correlation.coefficient)))
                    .stroke(strengthColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 44, height: 44)
                    .rotationEffect(.degrees(-90))
                Text(String(format: "%.0f%%", abs(correlation.coefficient) * 100))
                    .font(.caption2.bold())
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: correlation.metricA.iconName)
                    Text(correlation.metricA.displayName)
                    Image(systemName: correlation.coefficient > 0 ? "arrow.right" : "arrow.left.arrow.right")
                        .font(.caption)
                    Image(systemName: correlation.metricB.iconName)
                    Text(correlation.metricB.displayName)
                }
                .font(.caption.bold())

                Text(correlation.insight)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Text(correlation.strength.rawValue)
                .font(.caption2)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(strengthColor.opacity(0.15), in: Capsule())
                .foregroundStyle(strengthColor)
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
    }

    private var strengthColor: Color {
        switch correlation.strength {
        case .strong: .red
        case .moderate: .orange
        case .weak: .yellow
        case .none: .gray
        }
    }
}
