import SwiftUI

struct DoctorReportView: View {
    let metrics: [MetricCardData]
    @State private var reportGenerator = DoctorReportGenerator()
    @State private var pdfData: Data?
    @State private var showShareSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                reportPreview
                generateButton
            }
            .padding()
        }
        .navigationTitle("Doctor Report")
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Health Report")
                    .font(.title2.bold())
                Text("Generate a PDF summary for your doctor")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "doc.text.fill")
                .font(.largeTitle)
                .foregroundStyle(.blue.gradient)
        }
    }

    // MARK: - Preview Sections

    private var reportPreview: some View {
        VStack(spacing: 12) {
            ReportPreviewCard(
                icon: "heart.text.clipboard",
                title: "Vital Signs",
                subtitle: "\(metrics.count) metrics tracked",
                color: .red
            )
            ReportPreviewCard(
                icon: "chart.line.uptrend.xyaxis",
                title: "Trend Analysis",
                subtitle: "7-day trends for all metrics",
                color: .blue
            )
            ReportPreviewCard(
                icon: "exclamationmark.triangle",
                title: "Anomalies",
                subtitle: "Unusual readings detected",
                color: .orange
            )
            ReportPreviewCard(
                icon: "shield.checkered",
                title: "Risk Assessment",
                subtitle: "Chronic condition risk factors",
                color: .purple
            )
            ReportPreviewCard(
                icon: "list.clipboard",
                title: "Recommendations",
                subtitle: "Personalized health suggestions",
                color: .green
            )
        }
    }

    // MARK: - Generate Button

    @ViewBuilder
    private var generateButton: some View {
        if reportGenerator.isGenerating {
            ProgressView("Generating report...")
                .padding()
        } else if let data = pdfData, let url = savePDF(data) {
            ShareLink(item: url) {
                Label("Share Report", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue.gradient, in: .rect(cornerRadius: 14))
                    .foregroundStyle(.white)
            }

            Button {
                Task { await regenerate() }
            } label: {
                Label("Regenerate", systemImage: "arrow.clockwise")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } else {
            Button {
                Task { await regenerate() }
            } label: {
                Label("Generate Report", systemImage: "doc.badge.plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue.gradient, in: .rect(cornerRadius: 14))
                    .foregroundStyle(.white)
            }
        }
    }

    private func regenerate() async {
        pdfData = await reportGenerator.generateReport(metrics: metrics)
    }

    private func savePDF(_ data: Data) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VitalView_Health_Report.pdf")
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - Report Preview Card

private struct ReportPreviewCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
    }
}
