import SwiftUI

struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "heart.text.clipboard.fill",
            title: "Your Health, Visualized",
            description: "VitalView transforms your Apple Health data into beautiful 2D charts and immersive 3D spatial visualizations.",
            color: .red
        ),
        OnboardingPage(
            icon: "hand.raised.fill",
            title: "Private by Design",
            description: "Your health data never leaves your device. Only your preferences and annotations sync via iCloud.",
            color: .blue
        ),
        OnboardingPage(
            icon: "visionpro.fill",
            title: "Spatial Experience",
            description: "Walk through your health data in immersive 3D landscapes. Pinch to zoom, tap to inspect, and gaze to explore.",
            color: .purple
        ),
        OnboardingPage(
            icon: "brain.head.profile.fill",
            title: "AI Insights",
            description: "On-device intelligence finds patterns, detects anomalies, and generates personalized health insights.",
            color: .orange
        ),
    ]

    var body: some View {
        VStack(spacing: 32) {
            TabView(selection: $currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    pageView(page)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 400)

            HStack(spacing: 16) {
                if currentPage > 0 {
                    Button("Back") {
                        withAnimation { currentPage -= 1 }
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                if currentPage < pages.count - 1 {
                    Button("Next") {
                        withAnimation { currentPage += 1 }
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Get Started") {
                        hasCompletedOnboarding = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                }
            }
            .padding(.horizontal, 40)
        }
        .padding()
    }

    private func pageView(_ page: OnboardingPage) -> some View {
        VStack(spacing: 20) {
            Image(systemName: page.icon)
                .font(.system(size: 64))
                .foregroundStyle(page.color.gradient)
                .padding()
                .background(page.color.opacity(0.1), in: Circle())

            Text(page.title)
                .font(.title.bold())
                .multilineTextAlignment(.center)

            Text(page.description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct OnboardingPage {
    let icon: String
    let title: String
    let description: String
    let color: Color
}
