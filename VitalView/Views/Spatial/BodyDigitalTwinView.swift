import SwiftUI
import RealityKit

struct BodyDigitalTwinView: View {
    let metrics: [MetricCardData]
    @State private var bodyModel: BodyModel?
    @State private var selectedPartInfo: BodyPartInfo?
    @State private var heartBeatTimer: Timer?
    @State private var isLoaded = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 3D Body
                RealityView { content in
                    let model = BodyModelBuilder.build()

                    // Scale up so the body is clearly visible in a 2D window
                    model.root.scale = SIMD3<Float>(repeating: 1.5)
                    // Center the body in the view
                    model.root.position = [0, 0, 0]

                    // Add a subtle ambient light
                    let lightEntity = Entity()
                    var pointLight = PointLightComponent(
                        color: .white,
                        intensity: 2000,
                        attenuationRadius: 5
                    )
                    lightEntity.components.set(pointLight)
                    lightEntity.position = [0, 1, 1]
                    content.add(lightEntity)

                    content.add(model.root)
                    bodyModel = model
                    isLoaded = true

                    // Apply health data colors
                    BodyModelBuilder.updateColors(body: model, metrics: metrics)
                } update: { content in
                    // Update colors when metrics change
                    if let model = bodyModel {
                        BodyModelBuilder.updateColors(body: model, metrics: metrics)
                    }
                }
                .gesture(
                    SpatialTapGesture()
                        .targetedToAnyEntity()
                        .onEnded { value in
                            let tappedName = value.entity.name
                            if let info = BodyModelBuilder.infoForPart(named: tappedName, metrics: metrics) {
                                withAnimation(.spring(duration: 0.3)) {
                                    selectedPartInfo = selectedPartInfo?.name == info.name ? nil : info
                                }
                            }
                        }
                )

                if !isLoaded {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading 3D Body...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // Overlay panels
                VStack {
                    // Top: Title bar
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("3D Health Body")
                                .font(.headline)
                            Text("Tap body parts to inspect")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.85).opacity(0.9), in: .rect(cornerRadius: 12))
                        Spacer()
                        legendPanel
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    Spacer()

                    // Bottom: Selected part info
                    if let info = selectedPartInfo {
                        partInfoPanel(info)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .padding(.horizontal)
                            .padding(.bottom, 8)
                    }
                }
            }
        }
        .frame(minHeight: 500)
        .onAppear { startHeartBeat() }
        .onDisappear { stopAnimations() }
    }

    // MARK: - Part Info Panel

    private func partInfoPanel(_ info: BodyPartInfo) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle()
                    .fill(info.status.color)
                    .frame(width: 14, height: 14)
                Text(info.name)
                    .font(.headline)
                Spacer()
                Text(info.status.rawValue)
                    .font(.caption.bold())
                    .foregroundStyle(info.status.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(info.status.color.opacity(0.2), in: Capsule())
            }

            Text(info.details)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                ForEach(info.metrics, id: \.self) { metric in
                    Label(metric.displayName, systemImage: metric.iconName)
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.secondarySystemBackground), in: Capsule())
                }
            }
        }
        .padding()
        .background(Color.white.opacity(0.85).opacity(0.95), in: .rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(info.status.color.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Legend

    private var legendPanel: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                Circle().fill(.green).frame(width: 8, height: 8)
                Text("Healthy").font(.caption2)
            }
            HStack(spacing: 4) {
                Circle().fill(.yellow).frame(width: 8, height: 8)
                Text("Watch").font(.caption2)
            }
            HStack(spacing: 4) {
                Circle().fill(.red).frame(width: 8, height: 8)
                Text("Concern").font(.caption2)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.85).opacity(0.9), in: .rect(cornerRadius: 10))
    }

    // MARK: - Animations

    private func startHeartBeat() {
        guard let hr = metrics.first(where: { $0.type == .heartRate }) else { return }
        let bpm = hr.currentValue
        let interval = 60.0 / max(bpm, 40)
        heartBeatTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            if let heart = bodyModel?.heart {
                BodyModelBuilder.animateHeartBeat(heart: heart, bpm: bpm)
            }
        }
    }

    private func stopAnimations() {
        heartBeatTimer?.invalidate()
        heartBeatTimer = nil
    }
}

// MARK: - Smart Alerts View

struct SmartAlertsView: View {
    let metrics: [MetricCardData]
    @State private var alerts: [SmartAlert] = []
    private let engine = SmartAlertEngine()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Smart Alerts")
                            .font(.title2.bold())
                        Text("Contextual health notifications")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    alertSummary
                }

                if alerts.isEmpty {
                    ContentUnavailableView(
                        "No Alerts",
                        systemImage: "bell.badge",
                        description: Text("All your health metrics look good!")
                    )
                } else {
                    ForEach(alerts) { alert in
                        SmartAlertCard(alert: alert)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Smart Alerts")
        .onAppear {
            alerts = engine.generateAlerts(from: metrics)
        }
    }

    private var alertSummary: some View {
        HStack(spacing: 8) {
            let critical = alerts.filter { $0.severity == .critical }.count
            let warnings = alerts.filter { $0.severity == .warning }.count
            let info = alerts.filter { $0.severity == .info }.count

            if critical > 0 {
                Label("\(critical)", systemImage: "xmark.octagon.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.red)
            }
            if warnings > 0 {
                Label("\(warnings)", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
            }
            if info > 0 {
                Label("\(info)", systemImage: "info.circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
            }
        }
    }
}

// MARK: - Smart Alert Card

private struct SmartAlertCard: View {
    let alert: SmartAlert

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: alert.severity.iconName)
                    .font(.title3)
                    .foregroundStyle(severityColor)
                    .frame(width: 36, height: 36)
                    .background(severityColor.opacity(0.15), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(alert.title)
                        .font(.subheadline.bold())
                    Text(alert.category.rawValue)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(alert.severity.label)
                    .font(.caption2.bold())
                    .foregroundStyle(severityColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(severityColor.opacity(0.2), in: Capsule())
            }

            Text(alert.message)
                .font(.caption)
                .foregroundStyle(.primary)

            HStack(spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .font(.caption2)
                    .foregroundStyle(.yellow)
                Text(alert.actionable)
                    .font(.caption2)
                    .foregroundStyle(.primary)
            }
            .padding(10)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 8))

            HStack(spacing: 4) {
                ForEach(alert.relatedMetrics, id: \.self) { metric in
                    Image(systemName: metric.iconName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.thickMaterial, in: .rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(severityColor.opacity(0.4), lineWidth: 1.5)
        )
    }

    private var severityColor: Color {
        switch alert.severity {
        case .critical: .red
        case .warning: .orange
        case .info: .blue
        }
    }
}
