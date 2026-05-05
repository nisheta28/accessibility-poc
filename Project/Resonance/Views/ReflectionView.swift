import SwiftUI

struct ReflectionView: View {
    let artwork: Artwork

    @Environment(AppNavigationPath.self) private var navigation
    @State private var viewModel = ReflectionViewModel()
    @AccessibilityFocusState private var promptFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // Prompt
                VStack(alignment: .leading, spacing: 8) {
                    Text("What stands out to you?")
                        .font(.resonanceTitle2)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($promptFocused)

                    Text("There are no right or wrong answers. Share what this artwork brought up for you.")
                        .font(.resonanceSubheadline)
                        .foregroundStyle(.secondary)
                }

                // Text reflection
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your thoughts")
                        .font(.resonanceCaption)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                    TextEditor(text: $viewModel.reflectionText)
                        .frame(minHeight: 120)
                        .padding(10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .accessibilityLabel("Your reflection")
                        .accessibilityHint("Type your thoughts about the artwork")
                        .accessibilityValue(viewModel.reflectionText.isEmpty ? "Empty" : viewModel.reflectionText)
                }

                // Voice recording
                VStack(alignment: .leading, spacing: 10) {
                    Text("Or record your voice")
                        .font(.resonanceCaption)
                        .foregroundStyle(.secondary)

                    Button {
                        viewModel.toggleRecording()
                        if viewModel.isRecording {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        } else {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: viewModel.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                .font(.title2)
                                .foregroundStyle(viewModel.isRecording ? .red : .accentColor)

                            Text(viewModel.recordButtonLabel)
                                .font(.resonanceSubheadlineBold)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                    .accessibilityLabel(viewModel.recordButtonLabel)
                    .accessibilityHint(viewModel.recordButtonHint)
                    .accessibilityValue(viewModel.isRecording ? "Recording in progress" : "")
                    .accessibilityAddTraits(.isButton)

                    if !viewModel.recordingManager.permissionGranted {
                        Text("Microphone access is needed to record. Please enable it in Settings.")
                            .font(.resonanceCaption)
                            .foregroundStyle(.secondary)
                    }
                }

                // Actions
                HStack(spacing: 12) {
                    Button("Skip") {
                        navigation.push(.social(artwork))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Skip reflection")
                    .accessibilityHint("Go directly to community interpretations")

                    Button("Continue") {
                        navigation.push(.social(artwork))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Continue")
                    .accessibilityHint("Save your reflection and see community interpretations")
                }
            }
            .padding()
        }
        .navigationTitle("Your Reflection")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            UIAccessibility.post(notification: .screenChanged, argument: nil)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(100))
                promptFocused = true
            }
        }
    }
}
