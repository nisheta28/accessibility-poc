import SwiftUI
import UIKit

struct LensSelectionView: View {
    let artwork: Artwork
    let namespace: Namespace.ID

    @Environment(AppNavigationPath.self) private var navigation
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewModel: LensSelectionViewModel
    @State private var playbackViewModel: AudioPlaybackViewModel?
    @State private var isPlaybackActive = false

    // Gradient background
    @State private var artworkColors: [Color] = []

    // Seek feedback
    @State private var showSeekForward = false
    @State private var showSeekBackward = false

    @AccessibilityFocusState private var focusedLens: LensType?
    @AccessibilityFocusState private var playButtonFocused: Bool

    private let cardTopFraction: CGFloat = 0.34
    private let blendHeight: CGFloat = 120
    private let morphDuration: Double = 0.55

    init(artwork: Artwork, namespace: Namespace.ID) {
        self.artwork = artwork
        self.namespace = namespace
        _viewModel = State(initialValue: LensSelectionViewModel(artwork: artwork))
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                backgroundLayer(geo: geo)

                VStack(spacing: 0) {
                    Color.clear.frame(height: geo.size.height * cardTopFraction)
                    cardBody(geo: geo)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .ignoresSafeArea()
        .navigationTitle("")
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .accessibilityAction(.magicTap) { playbackViewModel?.togglePlayback() }
        .accessibilityAction(.escape) {
            if isPlaybackActive {
                playbackViewModel?.stop()
                withAnimation(morphAnimation) { isPlaybackActive = false }
            } else {
                navigation.pop()
            }
        }
        .task {
            if let uiImage = UIImage(named: artwork.thumbnailName) {
                let colors = await Task.detached(priority: .background) {
                    uiImage.dominantColors(count: 4)
                }.value
                artworkColors = colors
            }
        }
        .onAppear {
            UIAccessibility.post(notification: .screenChanged, argument: nil)
            guard !isPlaybackActive else { return }
            UIAccessibility.post(
                notification: .announcement,
                argument: "Lens selection for \(artwork.title). Choose how you want to experience this artwork."
            )
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(150))
                focusedLens = .emotional
            }
        }
        .onDisappear { playbackViewModel?.stop() }
    }

    private var morphAnimation: Animation {
        reduceMotion ? .linear(duration: 0) : .easeInOut(duration: morphDuration)
    }

    private var cardAnimation: Animation {
        reduceMotion ? .linear(duration: 0) : .easeInOut(duration: 0.3)
    }

    // MARK: - Background

    @ViewBuilder
    private func backgroundLayer(geo: GeometryProxy) -> some View {
        // Animated gradient fades in on playback — reacts to audio word beat
        if !artworkColors.isEmpty {
            ArtworkGradientBackground(
                colors: artworkColors,
                isAnimating: playbackViewModel?.playbackState == .playing,
                wordBeat: playbackViewModel?.wordBeat ?? 0
            )
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .overlay(darkGradientOverlay)
            .opacity(isPlaybackActive ? 1 : 0)
            // Removed delay(0.1) for smoother transition
            .animation(morphAnimation, value: isPlaybackActive)
        }

        // Artwork image fades out when playback starts
        // Removed blur(radius:) as it was described as "janky"
        Image(artwork.thumbnailName)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .matchedGeometryEffect(id: "artwork-\(artwork.id)", in: namespace)
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .opacity(isPlaybackActive ? 0 : 1)
            .accessibilityHidden(true)
            .overlay(darkGradientOverlay)
            .animation(morphAnimation, value: isPlaybackActive)
    }

    private var darkGradientOverlay: some View {
        LinearGradient(
            stops: [
                .init(color: .clear,               location: 0.00),
                .init(color: .black.opacity(0.20), location: 0.45), // Lighter
                .init(color: .black.opacity(0.45), location: 0.70), // Lighter
                .init(color: .black.opacity(0.70), location: 1.00)  // Lighter
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Card

    @ViewBuilder
    private func cardBody(geo: GeometryProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {

            // Header — title always shown; subtitle only in lens-selection mode
            VStack(alignment: .leading, spacing: 6) {
                Text(artwork.title)
                    .font(.resonanceTitle)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)

                if !isPlaybackActive {
                    Text("How do you want to experience this artwork?")
                        .font(.resonanceSubheadline)
                        .foregroundStyle(.white.opacity(0.78))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 20)
            .animation(cardAnimation, value: isPlaybackActive)

            // Swappable content panel
            ZStack {
                if isPlaybackActive, let pvm = playbackViewModel {
                    audioPanel(geo: geo, pvm: pvm)
                        .transition(.opacity)
                } else {
                    lensPanel(geo: geo)
                        .transition(.opacity)
                }
            }
            .animation(cardAnimation, value: isPlaybackActive)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(alignment: .top) {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [.clear, Color(.systemBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: blendHeight)
                Color(.systemBackground)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Lens selection panel

    private func lensPanel(geo: GeometryProxy) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                ForEach(LensType.allCases, id: \.self) { lens in
                    let isSelected = viewModel.selectedLens == lens
                    Button {
                        launchPlayback(for: lens)
                    } label: {
                        LensCardView(lens: lens, isSelected: isSelected)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(lens.displayName) lens. \(lens.tagline)")
                    .accessibilityHint("Double-tap to start this description")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityFocused($focusedLens, equals: lens)
                }
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 0)
                .frame(height: geo.safeAreaInsets.bottom + 32)
        }
    }

    /// Selects a lens and immediately transitions to audio playback.
    private func launchPlayback(for lens: LensType) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        viewModel.selectedLens = lens
        let pvm = AudioPlaybackViewModel(artwork: artwork, lens: lens)
        playbackViewModel = pvm
        withAnimation(morphAnimation) { isPlaybackActive = true }
        UIAccessibility.post(
            notification: .announcement,
            argument: "Starting \(lens.displayName) description"
        )
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            pvm.startPlayback()
            // Don't redirect VoiceOver focus to the play button — the description speech
            // is already starting and "Pause, button" announcement would compete with it.
            // Magic tap (two-finger double-tap anywhere) is the primary VoiceOver control.
        }
    }

    // MARK: - Audio panel

    private func audioPanel(geo: GeometryProxy, pvm: AudioPlaybackViewModel) -> some View {
        ZStack(alignment: .bottom) {
            // Full-area gesture overlay — primary BLV interaction layer.
            // Single tap = play/pause.
            // Double tap left half = skip back 10s. Double tap right half = skip forward 10s.
            // Long hold left = fast rewind. Long hold right = fast forward.
            // Long hold + drag = scrub to any position.
            PlaybackGestureOverlay(
                currentProgress: pvm.displayProgress,
                onSingleTap: { pvm.togglePlayback() },
                onSeekBackward: { pvm.skipBackward(); flashSeek(forward: false) },
                onSeekForward: { pvm.skipForward(); flashSeek(forward: true) },
                onScrubBegan: { pvm.isScrubbing = true; pvm.scrubProgress = pvm.progress },
                onScrubChanged: { p in pvm.scrubProgress = p },
                onScrubEnded: { p in pvm.isScrubbing = false; pvm.seekTo(progress: p) },
                onFastForwardBegan: { pvm.startFastForward(); flashSeek(forward: true) },
                onFastRewindBegan: { pvm.startFastRewind(); flashSeek(forward: false) },
                onFastSeekEnded: { pvm.stopFastSeek() }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)

            // Content column
            VStack(spacing: 0) {
                // Transcript — bounded, scrolls within
                transcriptPanel(pvm: pvm)
                    .frame(maxWidth: .infinity, maxHeight: 160)

                // Big skip zones — visual only, gestures handled by overlay above
                skipZones(pvm: pvm)
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .allowsHitTesting(false)

                // Instructions — sighted users only; hidden from VoiceOver (gestures don't
                // apply in VoiceOver mode and would confuse rather than help)
                Text("Double tap the sides to skip 10s · Hold to fast-seek · Drag to scrub")
                    .font(.resonanceCaption)
                    .foregroundStyle(.primary.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                Spacer()

                // Scrubber + optional reflect button
                VStack(spacing: 14) {
                    timeAndScrubber(pvm: pvm)
                    if pvm.playbackState == .finished {
                        reflectButton(geo: geo, pvm: pvm)
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(reduceMotion ? nil : .spring(), value: pvm.playbackState == .finished)
                .padding(.horizontal, 20)
                .padding(.bottom, geo.safeAreaInsets.bottom + 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Seek flash labels — float above controls
            seekFeedbackOverlay
                .padding(.horizontal, 36)
                .padding(.bottom, 110)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Skip zones with center play button

    /// Three-column row: [skip back rect] [play button] [skip forward rect]
    ///
    /// The rectangles pass touches through to the PlaybackGestureOverlay below
    /// (double-tap = skip 10s, hold = fast seek, hold+drag = scrub).
    /// For VoiceOver users the rectangles carry `.accessibilityAction(.default)` so
    /// double-tapping an element in VoiceOver calls the skip action directly.
    private func skipZones(pvm: AudioPlaybackViewModel) -> some View {
        HStack(spacing: 10) {
            // Left — skip back
            skipZoneRect(
                icon: "gobackward.10",
                label: "−10s",
                a11yLabel: "Skip back 10 seconds",
                a11yHint: "Double-tap to rewind. Hold to fast-rewind.",
                action: { pvm.skipBackward(); flashSeek(forward: false) }
            )

            // Center — play / pause button (largest, filled, real interactive)
            Button {
                pvm.togglePlayback()
            } label: {
                Image(systemName: pvm.playbackState == .playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(Color(.systemBackground))
                    .frame(width: 90, height: 90)
                    .background(Color.primary)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 3)
            }
            .accessibilityLabel(pvm.playButtonLabel)
            .accessibilityHint("Double-tap to \(pvm.playbackState == .playing ? "pause" : "play") the narration")
            .accessibilityAddTraits(pvm.playbackState != .playing ? .startsMediaSession : [])
            .accessibilityFocused($playButtonFocused)
            .frame(width: 100)

            // Right — skip forward
            skipZoneRect(
                icon: "goforward.10",
                label: "+10s",
                a11yLabel: "Skip forward 10 seconds",
                a11yHint: "Double-tap to skip ahead. Hold to fast-forward.",
                action: { pvm.skipForward(); flashSeek(forward: true) }
            )
        }
        .frame(height: 140)
    }

    private func skipZoneRect(
        icon: String,
        label: String,
        a11yLabel: String,
        a11yHint: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 36, weight: .medium))
                .foregroundStyle(.primary.opacity(0.70))
            Text(label)
                .font(.resonanceSubheadline)
                .foregroundStyle(.primary.opacity(0.55))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Pass touches through so PlaybackGestureOverlay receives double-tap / hold
        .allowsHitTesting(false)
        // VoiceOver: element is focusable and activatable
        .accessibilityLabel(a11yLabel)
        .accessibilityHint(a11yHint)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, action)
    }

    // MARK: - Transcript

    private func transcriptPanel(pvm: AudioPlaybackViewModel) -> some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(pvm.transcriptLines) { line in
                        let isActive = line.id == pvm.activeLineIndex
                        Text(line.text)
                            .font(isActive ? .resonanceTitle3 : .resonanceBody)
                            .fontWeight(isActive ? .semibold : .regular)
                            .foregroundStyle(isActive ? Color.primary : Color.primary.opacity(0.35))
                            .id(line.id)
                            .animation(reduceMotion ? nil : .spring(duration: 0.3), value: isActive)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .accessibilityHidden(true)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.00),
                        .init(color: .black, location: 0.08),
                        .init(color: .black, location: 0.85),
                        .init(color: .clear, location: 1.00)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .onChange(of: pvm.activeLineIndex) { _, newIndex in
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    // MARK: - Time + scrubber

    private func timeAndScrubber(pvm: AudioPlaybackViewModel) -> some View {
        HStack(spacing: 8) {
            Text(pvm.elapsedTimeString)
                .font(.resonanceCaption)
                .monospacedDigit()
                .foregroundStyle(.primary.opacity(0.75))
                .frame(width: 34, alignment: .leading)

            GeometryReader { sg in
                let filled = max(0.0, sg.size.width * pvm.displayProgress)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.20))
                        .frame(height: 3)
                    Capsule()
                        .fill(Color.primary)
                        .frame(width: filled, height: 3)
                    Circle()
                        .fill(Color.primary)
                        .frame(width: 13, height: 13)
                        .offset(x: max(0, filled - 6.5))
                        .scaleEffect(pvm.isScrubbing ? 1.4 : 1.0)
                        .animation(reduceMotion ? nil : .spring(duration: 0.15), value: pvm.isScrubbing)
                }
                .frame(height: 13)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let p = max(0, min(1, value.location.x / sg.size.width))
                            pvm.isScrubbing = true
                            pvm.scrubProgress = p
                        }
                        .onEnded { value in
                            let p = max(0, min(1, value.location.x / sg.size.width))
                            pvm.isScrubbing = false
                            pvm.seekTo(progress: p)
                        }
                )
            }
            .frame(height: 24)
            .accessibilityLabel("Playback progress")
            .accessibilityValue(pvm.accessibilityProgressValue)
            .accessibilityAdjustableAction { direction in
                let step = 0.05
                switch direction {
                case .increment: pvm.seekTo(progress: min(1, pvm.displayProgress + step))
                case .decrement: pvm.seekTo(progress: max(0, pvm.displayProgress - step))
                @unknown default: break
                }
            }

            Text("-\(pvm.remainingTimeString)")
                .font(.resonanceCaption)
                .monospacedDigit()
                .foregroundStyle(.primary.opacity(0.75))
                .frame(width: 34, alignment: .trailing)
        }
    }

    // MARK: - Seek feedback

    private var seekFeedbackOverlay: some View {
        HStack {
            if showSeekBackward {
                seekLabel(text: "−10s")
                    .transition(.opacity.combined(with: .scale(scale: 0.80)))
            }
            Spacer()
            if showSeekForward {
                seekLabel(text: "+10s")
                    .transition(.opacity.combined(with: .scale(scale: 0.80)))
            }
        }
        .animation(.easeOut(duration: 0.18), value: showSeekBackward)
        .animation(.easeOut(duration: 0.18), value: showSeekForward)
    }

    private func seekLabel(text: String) -> some View {
        Text(text)
            .font(.resonanceTitle3)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func flashSeek(forward: Bool) {
        if forward {
            withAnimation { showSeekForward = true }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(750))
                withAnimation { showSeekForward = false }
            }
        } else {
            withAnimation { showSeekBackward = true }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(750))
                withAnimation { showSeekBackward = false }
            }
        }
    }

    // MARK: - Reflect button

    private func reflectButton(geo: GeometryProxy, pvm: AudioPlaybackViewModel) -> some View {
        Button {
            navigation.push(.reflection(artwork))
        } label: {
            Text("Reflect on this")
                .font(.resonanceHeadline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .accessibilityLabel("Reflect on this")
        .accessibilityHint("Opens a prompt to share your thoughts about the artwork")
        .frame(minHeight: 44)
    }
}
