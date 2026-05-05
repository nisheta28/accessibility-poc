import Foundation
import SwiftUI
import Combine

// MARK: - TranscriptLine

struct TranscriptLine: Identifiable {
    let id: Int
    let text: String
    /// Fraction (0–1) of total text where this line starts.
    let startFraction: Double
    /// Fraction (0–1) of total text where this line ends.
    let endFraction: Double
}

// MARK: - ViewModel

@Observable
final class AudioPlaybackViewModel {
    let artwork: Artwork
    let lens: LensType
    let speechManager: SpeechManager

    // Forwarded from SpeechManager via Combine
    var playbackState: PlaybackState = .idle
    var progress: Double = 0
    var isScrubbing: Bool = false
    var scrubProgress: Double = 0

    /// Dominant colors extracted from the artwork thumbnail (async).
    var dominantColors: [Color] = [.blue, .purple]
    /// Mirrors SpeechManager.wordBeatCount — increments each word boundary for blob pulsing.
    var wordBeat: Int = 0

    /// Sentence-level transcript lines with fractional position info.
    let transcriptLines: [TranscriptLine]

    var lensDescription: String { artwork.lenses[lens].description }

    var playButtonLabel: String {
        switch playbackState {
        case .playing:  return "Pause"
        case .paused:   return "Resume"
        default:        return "Play"
        }
    }

    var accessibilityProgressValue: String {
        "\(Int(progress * 100)) percent complete"
    }

    var displayProgress: Double { isScrubbing ? scrubProgress : progress }

    // MARK: - Time

    var elapsedTimeString: String {
        formatTime(speechManager.estimatedElapsedSeconds)
    }

    var remainingTimeString: String {
        let remaining = max(0, speechManager.estimatedTotalSeconds - speechManager.estimatedElapsedSeconds)
        return formatTime(remaining)
    }

    // MARK: - Active transcript line

    /// Index of the transcript line currently being spoken.
    var activeLineIndex: Int {
        let p = displayProgress
        return transcriptLines.last(where: { $0.startFraction <= p })?.id ?? 0
    }

    private var cancellables: Set<AnyCancellable> = []
    private var fastSeekTask: Task<Void, Never>?

    init(artwork: Artwork, lens: LensType, speechManager: SpeechManager = .shared) {
        self.artwork = artwork
        self.lens = lens
        self.speechManager = speechManager
        self.transcriptLines = AudioPlaybackViewModel.buildTranscriptLines(
            from: artwork.lenses[lens].description
        )

        // Bridge ObservableObject → @Observable
        speechManager.$state
            .sink { [weak self] state in self?.playbackState = state }
            .store(in: &cancellables)

        speechManager.$progress
            .sink { [weak self] p in self?.progress = p }
            .store(in: &cancellables)

        speechManager.$wordBeatCount
            .sink { [weak self] beat in self?.wordBeat = beat }
            .store(in: &cancellables)
        // dominantColors is populated by the View via .task after init
    }

    func startPlayback() {
        speechManager.speak(lensDescription)
    }

    func togglePlayback() {
        switch playbackState {
        case .playing:           speechManager.pause()
        case .paused:            speechManager.resume()
        case .idle, .finished:   speechManager.speak(lensDescription)
        }
    }

    func skipForward() { speechManager.skipForward() }
    func skipBackward() { speechManager.skipBackward() }
    func seekTo(progress targetProgress: Double) { speechManager.seekTo(progress: targetProgress) }

    func replay() {
        speechManager.replay()
    }

    func stop() {
        speechManager.stop()
    }

    /// Begins fast-forwarding — seeks ahead repeatedly until `stopFastSeek()` is called.
    func startFastForward() {
        fastSeekTask?.cancel()
        fastSeekTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                self.speechManager.skipForward(seconds: 5)
                try? await Task.sleep(for: .milliseconds(350))
            }
        }
    }

    /// Begins fast-rewinding — seeks backward repeatedly until `stopFastSeek()` is called.
    func startFastRewind() {
        fastSeekTask?.cancel()
        fastSeekTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                self.speechManager.skipBackward(seconds: 5)
                try? await Task.sleep(for: .milliseconds(350))
            }
        }
    }

    func stopFastSeek() {
        fastSeekTask?.cancel()
        fastSeekTask = nil
    }

    // MARK: - Helpers

    private func formatTime(_ seconds: Double) -> String {
        let s = Int(seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// Splits `text` into sentences, tracking each one's fractional position in the full text.
    private static func buildTranscriptLines(from text: String) -> [TranscriptLine] {
        guard !text.isEmpty else { return [] }
        let total = text.count
        var results: [TranscriptLine] = []
        var lineIndex = 0
        var lineStart = text.startIndex

        var i = text.startIndex
        while i < text.endIndex {
            let ch = text[i]
            let next = text.index(after: i)

            if ch == "." || ch == "!" || ch == "?" {
                let lineText = String(text[lineStart..<next]).trimmingCharacters(in: .whitespaces)
                if !lineText.isEmpty {
                    let startOff = text.distance(from: text.startIndex, to: lineStart)
                    let endOff   = text.distance(from: text.startIndex, to: next)
                    results.append(TranscriptLine(
                        id: lineIndex,
                        text: lineText,
                        startFraction: Double(startOff) / Double(total),
                        endFraction: Double(endOff) / Double(total)
                    ))
                    lineIndex += 1
                }
                // Skip whitespace after punctuation
                var skip = next
                while skip < text.endIndex && text[skip] == " " {
                    skip = text.index(after: skip)
                }
                lineStart = skip
            }
            i = next
        }

        // Trailing text with no terminal punctuation
        if lineStart < text.endIndex {
            let lineText = String(text[lineStart...]).trimmingCharacters(in: .whitespaces)
            if !lineText.isEmpty {
                let startOff = text.distance(from: text.startIndex, to: lineStart)
                results.append(TranscriptLine(
                    id: lineIndex,
                    text: lineText,
                    startFraction: Double(startOff) / Double(total),
                    endFraction: 1.0
                ))
            }
        }

        return results.isEmpty
            ? [TranscriptLine(id: 0, text: text, startFraction: 0, endFraction: 1.0)]
            : results
    }
}
