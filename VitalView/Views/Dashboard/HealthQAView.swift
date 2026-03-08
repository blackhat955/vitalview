import SwiftUI

// MARK: - Health Q&A View Model

@Observable
final class HealthQAViewModel {
    var messages: [ChatMessage] = []
    var inputText = ""
    var isThinking = false
    var suggestedQuestions: [String] = [
        "How is my heart health?",
        "Am I getting enough sleep?",
        "Am I getting enough exercise?",
        "Give me a health summary",
        "Should I worry about my blood pressure?",
        "Am I drinking enough water?",
    ]

    private let engine = HealthQAEngine()
    var metrics: [MetricCardData] = []

    init() {
        messages.append(ChatMessage(
            content: "Hi! I'm your health assistant. Ask me anything about your health data and I'll analyze it for you.",
            isUser: false,
            suggestions: suggestedQuestions
        ))
    }

    func ask(_ question: String) {
        let userMessage = ChatMessage(content: question, isUser: true)
        messages.append(userMessage)
        inputText = ""
        isThinking = true

        // Simulate brief thinking delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [self] in
            let response = engine.answer(question: question, metrics: metrics)
            let botMessage = ChatMessage(
                content: response.answer,
                isUser: false,
                relatedMetrics: response.relatedMetrics,
                suggestions: response.suggestions
            )
            messages.append(botMessage)
            suggestedQuestions = response.suggestions
            isThinking = false
        }
    }
}

// MARK: - Health Q&A View

struct HealthQAView: View {
    let metrics: [MetricCardData]
    @State private var viewModel = HealthQAViewModel()
    @State private var scrollProxy: ScrollViewProxy?

    var body: some View {
        VStack(spacing: 0) {
            // Chat Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.messages) { message in
                            ChatBubbleView(message: message) { suggestion in
                                viewModel.ask(suggestion)
                            }
                            .id(message.id)
                        }

                        if viewModel.isThinking {
                            HStack {
                                ThinkingDotsView()
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(.regularMaterial, in: ChatBubbleShape(isUser: false))
                                Spacer()
                            }
                            .padding(.horizontal)
                            .id("thinking")
                        }
                    }
                    .padding(.vertical)
                }
                .onChange(of: viewModel.messages.count) {
                    withAnimation {
                        if let last = viewModel.messages.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                .onAppear {
                    scrollProxy = proxy
                }
            }

            Divider()

            // Suggested Questions
            if !viewModel.suggestedQuestions.isEmpty && viewModel.messages.count <= 2 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.suggestedQuestions, id: \.self) { q in
                            Button(q) {
                                viewModel.ask(q)
                            }
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.regularMaterial, in: Capsule())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
            }

            // Input
            HStack(spacing: 12) {
                TextField("Ask about your health...", text: $viewModel.inputText)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(.regularMaterial, in: .rect(cornerRadius: 20))

                Button {
                    guard !viewModel.inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    viewModel.ask(viewModel.inputText)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                }
                .disabled(viewModel.inputText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()
        }
        .navigationTitle("Health Q&A")
        .onAppear {
            viewModel.metrics = metrics
        }
    }
}

// MARK: - Chat Bubble

private struct ChatBubbleView: View {
    let message: ChatMessage
    let onSuggestionTap: (String) -> Void

    var body: some View {
        VStack(alignment: message.isUser ? .trailing : .leading, spacing: 8) {
            HStack {
                if message.isUser { Spacer() }

                VStack(alignment: .leading, spacing: 8) {
                    Text(message.content)
                        .font(.subheadline)
                        .textSelection(.enabled)

                    if !message.relatedMetrics.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(message.relatedMetrics.prefix(4), id: \.self) { metric in
                                Image(systemName: metric.iconName)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    message.isUser
                        ? AnyShapeStyle(.blue.gradient)
                        : AnyShapeStyle(.regularMaterial),
                    in: ChatBubbleShape(isUser: message.isUser)
                )
                .foregroundStyle(message.isUser ? .white : .primary)

                if !message.isUser { Spacer() }
            }

            // Inline suggestions
            if !message.isUser && !message.suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(message.suggestions, id: \.self) { suggestion in
                            Button(suggestion) {
                                onSuggestionTap(suggestion)
                            }
                            .font(.caption2)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.blue.opacity(0.1), in: Capsule())
                            .foregroundStyle(.blue)
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Chat Bubble Shape

private struct ChatBubbleShape: Shape {
    let isUser: Bool

    func path(in rect: CGRect) -> Path {
        let radius: CGFloat = 16
        let smallRadius: CGFloat = 4
        return Path { path in
            if isUser {
                path.addRoundedRect(
                    in: rect,
                    cornerRadii: .init(
                        topLeading: radius,
                        bottomLeading: radius,
                        bottomTrailing: smallRadius,
                        topTrailing: radius
                    )
                )
            } else {
                path.addRoundedRect(
                    in: rect,
                    cornerRadii: .init(
                        topLeading: radius,
                        bottomLeading: smallRadius,
                        bottomTrailing: radius,
                        topTrailing: radius
                    )
                )
            }
        }
    }
}

// MARK: - Thinking Dots

private struct ThinkingDotsView: View {
    @State private var phase = 0.0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(.secondary)
                    .frame(width: 6, height: 6)
                    .offset(y: sin(phase + Double(i) * 0.8) * 4)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                phase = .pi
            }
        }
    }
}
