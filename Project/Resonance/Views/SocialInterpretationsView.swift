import SwiftUI

struct SocialInterpretationsView: View {
    let artwork: Artwork

    @Environment(AppNavigationPath.self) private var navigation
    @State private var viewModel: SocialViewModel
    @State private var playingId: String?

    init(artwork: Artwork) {
        self.artwork = artwork
        _viewModel = State(initialValue: SocialViewModel(artwork: artwork))
    }

    var body: some View {
        List {
            // Similar section
            if !viewModel.similarInterpretations.isEmpty {
                Section {
                    ForEach(viewModel.similarInterpretations) { interpretation in
                        interpretationRow(interpretation)
                    }
                } header: {
                    Text(Interpretation.Tone.similar.sectionTitle)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHeading(.h2)
                }
            }

            // Opposing section
            if !viewModel.opposingInterpretations.isEmpty {
                Section {
                    ForEach(viewModel.opposingInterpretations) { interpretation in
                        interpretationRow(interpretation)
                    }
                } header: {
                    Text(Interpretation.Tone.opposing.sectionTitle)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHeading(.h2)
                }
            }

            // Start over
            Section {
                Button {
                    navigation.popToRoot()
                } label: {
                    Label("Explore another artwork", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 44)
                .accessibilityLabel("Explore another artwork")
                .accessibilityHint("Returns to the artwork selection screen")
            }
        }
        .navigationTitle("Other Perspectives")
        .navigationBarTitleDisplayMode(.inline)
        // Custom rotor for jumping between tone sections
        .accessibilityRotor("Perspectives") {
            AccessibilityRotorEntry("Similar perspectives", id: "similar")
            AccessibilityRotorEntry("Opposing perspectives", id: "opposing")
        }
        .onAppear {
            UIAccessibility.post(notification: .screenChanged, argument: nil)
            UIAccessibility.post(
                notification: .announcement,
                argument: viewModel.onAppearAnnouncement
            )
        }
    }

    // MARK: - Interpretation Row

    private func interpretationRow(_ interpretation: Interpretation) -> some View {
        let isPlaying = playingId == interpretation.id
        let rowId = interpretation.tone == .similar ? "similar" : "opposing"
        let hearLabel = isPlaying ? "Stop" : "Hear interpretation"
        let hearHint = isPlaying
            ? "Double-tap to stop"
            : "Double-tap to hear \(interpretation.author)'s interpretation read aloud"

        return VStack(alignment: .leading, spacing: 8) {
            interpretationHeader(interpretation, isPlaying: isPlaying, label: hearLabel, hint: hearHint)
            Text(interpretation.text)
                .font(.resonanceBody)
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(interpretation.author): \(interpretation.text)")
        .accessibilityHint("Double-tap to hear this interpretation read aloud")
        .accessibilityAction { playInterpretation(interpretation) }
        .id(rowId)
    }

    private func interpretationHeader(
        _ interpretation: Interpretation,
        isPlaying: Bool,
        label: String,
        hint: String
    ) -> some View {
        HStack {
            Text(interpretation.author)
                .font(.resonanceSubheadlineBold)
            Spacer()
            Button {
                playInterpretation(interpretation)
            } label: {
                Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
            }
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .accessibilityLabel(label)
            .accessibilityHint(hint)
        }
    }

    private func playInterpretation(_ interpretation: Interpretation) {
        if playingId == interpretation.id {
            SpeechManager.shared.stop()
            playingId = nil
        } else {
            playingId = interpretation.id
            SpeechManager.shared.speak("\(interpretation.author) says: \(interpretation.text)")
        }
    }
}
