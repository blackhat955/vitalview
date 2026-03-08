import SwiftUI

// MARK: - Accessibility Modifiers for Health Metrics

struct MetricAccessibilityModifier: ViewModifier {
    let metricName: String
    let value: String
    let unit: String
    let trend: String?

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .combine)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(accessibilityValue)
            .accessibilityHint("Double tap to view detailed chart")
            .accessibilityAddTraits(.isButton)
    }

    private var accessibilityLabel: Text {
        Text("\(metricName) metric card")
    }

    private var accessibilityValue: Text {
        if let trend {
            Text("Current value \(value) \(unit). \(trend)")
        } else {
            Text("Current value \(value) \(unit)")
        }
    }
}

// MARK: - Spatial Accessibility for 3D Content

struct SpatialAccessibilityModifier: ViewModifier {
    let description: String
    let hint: String

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(description)
            .accessibilityHint(hint)
            .accessibilityAddTraits(.isImage)
    }
}

// MARK: - Reduced Motion Support

struct ReducedMotionModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .animation(reduceMotion ? nil : .default, value: UUID())
    }
}

// MARK: - High Contrast Color Support

enum AccessibleColors {
    static func metricColor(for type: HealthMetricType, highContrast: Bool) -> Color {
        if highContrast {
            switch type {
            case .heartRate, .restingHeartRate: return .red
            case .heartRateVariability: return .purple
            case .bloodGlucose: return .blue
            case .stepCount, .activeEnergy: return .orange
            case .oxygenSaturation: return .cyan
            case .bodyMass: return .green
            case .bloodPressureSystolic, .bloodPressureDiastolic: return .orange
            case .respiratoryRate: return .mint
            case .bodyTemperature: return .yellow
            case .dietaryCarbohydrates: return .brown
            default: return Color(type.accentColor)
            }
        }
        return Color(type.accentColor)
    }

    // Avoid red/green only — always pair with shape or label
    static func severityColor(_ severity: Int, highContrast: Bool) -> Color {
        switch severity {
        case 2: return highContrast ? .white : .red
        case 1: return highContrast ? .yellow : .orange
        default: return highContrast ? .cyan : .green
        }
    }
}

private extension Color {
    init(_ name: String) {
        switch name {
        case "red": self = .red
        case "blue": self = .blue
        case "green": self = .green
        case "orange": self = .orange
        case "purple": self = .purple
        case "teal": self = .teal
        case "cyan": self = .cyan
        case "mint": self = .mint
        case "yellow": self = .yellow
        case "brown": self = .brown
        default: self = .primary
        }
    }
}

// MARK: - View Extensions

extension View {
    func metricAccessibility(name: String, value: String, unit: String, trend: String? = nil) -> some View {
        modifier(MetricAccessibilityModifier(metricName: name, value: value, unit: unit, trend: trend))
    }

    func spatialAccessibility(description: String, hint: String = "") -> some View {
        modifier(SpatialAccessibilityModifier(description: description, hint: hint))
    }
}
