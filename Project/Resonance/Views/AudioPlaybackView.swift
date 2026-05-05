import SwiftUI

struct AudioPlaybackView: View {
    let artwork: Artwork
    let lens: LensType

    @Environment(AppNavigationPath.self) private var navigation
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewModel: AudioPlaybackViewModel
    @AccessibilityFocusState private var playButtonFocused: Bool

    init(artwork: Artwork, lens: LensType) {
        self.artwork = artwork
        self.lens = lens
        _viewModel = State(initialValue: AudioPlaybackViewModel(artwork: artwork, lens: lens))
    }

    // MARK: - Body

    var body: some View {
        contentStack
            .background { gradientBackground }
            .navigationTitle(lens.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .accessibilityAction(.magicTap) { viewModel.togglePlayback() }
            .accessibilityAction(.escape) {
                viewModel.stop()
                navigation.pop()
            }
            .onAppear {
                UIAccessibility.post(notification: .screenChanged, argument: nil)
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(200))
                    viewModel.startPlayback()
                    playButtonFocused = true
                }
            }
            .task {
                // Load dominant colors here — UIImage available via SwiftUI import on iOS
                if let uiImage = UIImage(named: artwork.thumbnailName) {
                    let colors = await Task.detached(priority: .utility) {
                        uiImage.dominantColors(count: 4)
                    }.value
                    viewModel.dominantColors = colors
                }
            }
            .onDisappear { viewModel.stop() }
    }

    // MARK: - Content stack

    private var contentStack: some View {
        VStack(spacing: 0) {
            titleView
            transcriptView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            bottomControls
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: - Gradient background (extracted to keep body type-check simple)

    private var gradientBackground: some View {
        ZStack {
            ArtworkGradientBackground(
                colors: viewModel.dominantColors,
                isAnimating: viewModel.playbackState == .playing,
                wordBeat: viewModel.wordBeat
            )
            LinearGradient(
                stops: [
                    .init(color: .clear,               location: 0.00),
                    .init(color: .black.opacity(0.20),  location: 0.28),
                    .init(color: .black.opacity(0.70),  location: 0.55),
                    .init(color: .black.opacity(0.88),  location: 1.00)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    // MARK: - Title

    private var titleView: some View {
        Text(artwork.title)
            .font(.resonanceTitle2)
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity)
            .padding(.top, 16)
            .padding(.horizontal, 20)
    }

    // MARK: - Scrolling transcript (Apple Music lyrics style)

    private var transcriptView: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(viewModel.transcriptLines) { line in
                        transcriptLine(line)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 32)
            }
            .accessibilityHidden(true)
            // Fade mask — text fades at top/bottom edges, making the scroll container visible
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.00),
                        .init(color: .black, location: 0.08),
                        .init(color: .black, location: 0.88),
                        .init(color: .clear, location: 1.00)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .onChange(of: viewModel.activeLineIndex) { _, newIndex in
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    @ViewBuilder
    private func transcriptLine(_ line: TranscriptLine) -> some View {
        let isActive = line.id == viewModel.activeLineIndex
        Text(line.text)
            .font(isActive ? .resonanceTitle3 : .resonanceBody)
            .fontWeight(isActive ? .semibold : .regular)
            .foregroundStyle(isActive ? Color.white : Color.white.opacity(0.42))
            .shadow(color: .black.opacity(isActive ? 0.5 : 0.3), radius: 3, x: 0, y: 1)
            .id(line.id)
            .animation(reduceMotion ? nil : .spring(duration: 0.3), value: isActive)
    }

    // MARK: - Bottom controls

    private var bottomControls: some View {
        VStack(spacing: 18) {
            timeAndScrubber
            playbackControls
            if viewModel.playbackState == .finished {
                nextButton
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .spring(), value: viewModel.playbackState == .finished)
    }

    // MARK: - Time + scrubber row

    private var timeAndScrubber: some View {
        HStack(spacing: 8) {
            Text(viewModel.elapsedTimeString)
                .font(.resonanceCaption)
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.80))
                .frame(width: 34, alignment: .leading)
            scrubberView
            Text("-\(viewModel.remainingTimeString)")
                .font(.resonanceCaption)
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.80))
                .frame(width: 34, alignment: .trailing)
        }
    }

    // MARK: - Scrubber

    private var scrubberView: some View {
        GeometryReader { geo in
            let filled = max(0.0, geo.size.width * viewModel.displayProgress)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.25))
                    .frame(height: 3)
                Capsule()
                    .fill(Color.white)
                    .frame(width: filled, height: 3)
                Circle()
                    .fill(Color.white)
                    .frame(width: 13, height: 13)
                    // Center the thumb on the fill edge at all progress values.
                    // No max(0) clamp — that caused the thumb to lag behind the track.
                    .offset(x: filled - 6.5)
                    .scaleEffect(viewModel.isScrubbing ? 1.4 : 1.0)
                    .animation(reduceMotion ? nil : .spring(duration: 0.15), value: viewModel.isScrubbing)
            }
            .frame(width: geo.size.width, height: 13)
            // Center the track/thumb row in the taller touch area.
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let p = max(0, min(1, value.location.x / geo.size.width))
                        viewModel.isScrubbing = true
                        viewModel.scrubProgress = p
                    }
                    .onEnded { value in
                        let p = max(0, min(1, value.location.x / geo.size.width))
                        viewModel.isScrubbing = false
                        viewModel.seekTo(progress: p)
                    }
            )
        }
        .frame(height: 24)
        .accessibilityLabel("Playback progress")
        .accessibilityValue(viewModel.accessibilityProgressValue)
        .accessibilityAdjustableAction { direction in
            let step = 0.05
            switch direction {
            case .increment: viewModel.seekTo(progress: min(1, viewModel.displayProgress + step))
            case .decrement: viewModel.seekTo(progress: max(0, viewModel.displayProgress - step))
            @unknown default: break
            }
        }
    }

    // MARK: - Playback controls

    private var playbackControls: some View {
        HStack(spacing: 0) {
            labeledSkipButton(
                systemImage: "gobackward.10",
                label: "Back",
                a11yLabel: "Skip back 10 seconds",
                a11yHint: "Double-tap to rewind 10 seconds",
                action: { viewModel.skipBackward() }
            )
            Spacer()
            centerPlayButton
            Spacer()
            labeledSkipButton(
                systemImage: "goforward.10",
                label: "Forward",
                a11yLabel: "Skip forward 10 seconds",
                a11yHint: "Double-tap to skip ahead 10 seconds",
                action: { viewModel.skipForward() }
            )
        }
    }

    private var centerPlayButton: some View {
        VStack(spacing: 8) {
            Button {
                viewModel.togglePlayback()
            } label: {
                Image(systemName: playIcon)
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.black)
                    .frame(width: 68, height: 68)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            .accessibilityLabel(viewModel.playButtonLabel)
            .accessibilityHint("Double-tap to \(viewModel.playbackState == .playing ? "pause" : "play") the narration")
            .accessibilityAddTraits(viewModel.playbackState != .playing ? .startsMediaSession : [])
            .accessibilityFocused($playButtonFocused)

            Text(viewModel.playButtonLabel)
                .font(.resonanceCaption)
                .foregroundStyle(.white.opacity(0.80))
        }
    }

    @ViewBuilder
    private func labeledSkipButton(
        systemImage: String,
        label: String,
        a11yLabel: String,
        a11yHint: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 8) {
            Button(action: action) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Color.white.opacity(0.15))
                    .clipShape(Circle())
            }
            .accessibilityLabel(a11yLabel)
            .accessibilityHint(a11yHint)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())

            Text(label)
                .font(.resonanceCaption)
                .foregroundStyle(.white.opacity(0.80))
        }
    }

    private var playIcon: String {
        switch viewModel.playbackState {
        case .playing: return "pause.fill"
        default:       return "play.fill"
        }
    }

    // MARK: - Next button

    private var nextButton: some View {
        Button {
            navigation.push(.reflection(artwork))
        } label: {
            Text("Reflect on this")
                .font(.resonanceHeadline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .accessibilityLabel("Reflect on this")
        .accessibilityHint("Opens a prompt to share your thoughts about the artwork")
        .frame(minHeight: 44)
    }
}
