import AVFoundation
import UIKit

final class SpeechManager: NSObject, ObservableObject {
    static let shared = SpeechManager()

    @Published var state: PlaybackState = .idle
    @Published var progress: Double = 0
    /// Increments on each word boundary — consumers can pulse visuals to this beat.
    @Published private(set) var wordBeatCount: Int = 0

    private let synthesizer = AVSpeechSynthesizer()
    private var currentText: String = ""
    private var totalCharacters: Int = 0

    // Seek state: where the current utterance started within `currentText`
    private var speakingFromOffset: Int = 0
    // Most recent character position in the full text (updated each word boundary)
    private(set) var currentCharacterPosition: Int = 0

    // Approximate chars/sec at AVSpeechUtteranceDefaultSpeechRate (~150 wpm, ~5 chars/word)
    private let charsPerSecond: Double = 12.5

    /// Estimated total duration of the current text in seconds.
    var estimatedTotalSeconds: Double { Double(totalCharacters) / charsPerSecond }
    /// Estimated elapsed time in seconds based on current character position.
    var estimatedElapsedSeconds: Double { Double(currentCharacterPosition) / charsPerSecond }

    private override init() {
        super.init()
        synthesizer.delegate = self
        requestPersonalVoiceAuthorization()
    }

    // MARK: - Public API

    func speak(_ text: String) {
        currentText = text
        totalCharacters = text.count
        progress = 0
        speakingFromOffset = 0
        currentCharacterPosition = 0
        synthesizer.stopSpeaking(at: .immediate)
        activateAudioSession()

        let utterance = AVSpeechUtterance(string: text)
        utterance.prefersAssistiveTechnologySettings = true
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    // MARK: - Seeking

    /// Seek forward by `seconds` from the current position.
    func skipForward(seconds: Double = 10) {
        let target = currentCharacterPosition + Int(seconds * charsPerSecond)
        restartFrom(offset: min(target, totalCharacters - 1))
    }

    /// Seek backward by `seconds` from the current position.
    func skipBackward(seconds: Double = 10) {
        let target = currentCharacterPosition - Int(seconds * charsPerSecond)
        restartFrom(offset: max(0, target))
    }

    /// Jump to a normalized position (0–1) in the full text.
    func seekTo(progress targetProgress: Double) {
        let offset = Int(Double(totalCharacters) * max(0, min(1, targetProgress)))
        restartFrom(offset: offset)
    }

    /// Stops the current utterance and restarts speech from `offset` characters
    /// into `currentText`. Updates `progress` immediately so the UI stays in sync.
    private func restartFrom(offset: Int) {
        guard !currentText.isEmpty else { return }
        let safeOffset = max(0, min(offset, currentText.count - 1))

        speakingFromOffset = safeOffset
        currentCharacterPosition = safeOffset
        let newProgress = Double(safeOffset) / Double(totalCharacters)
        DispatchQueue.main.async { self.progress = newProgress }

        synthesizer.stopSpeaking(at: .immediate)
        activateAudioSession()

        let startIndex = currentText.index(currentText.startIndex, offsetBy: safeOffset)
        let substring = String(currentText[startIndex...])
        guard !substring.isEmpty else { return }

        let utterance = AVSpeechUtterance(string: substring)
        utterance.prefersAssistiveTechnologySettings = true
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    func pause() {
        guard state == .playing else { return }
        synthesizer.pauseSpeaking(at: .word)
    }

    func resume() {
        guard state == .paused else { return }
        synthesizer.continueSpeaking()
    }

    func stop() {
        synthesizer.stopSpeaking(at: .word)
    }

    func replay() {
        speak(currentText)
    }

    // MARK: - Audio Session

    private func activateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.duckOthers, .allowBluetoothA2DP])
        try? session.setActive(true)
    }

    private func deactivateAudioSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Personal Voice

    private func requestPersonalVoiceAuthorization() {
        AVSpeechSynthesizer.requestPersonalVoiceAuthorization { _ in }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension SpeechManager: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.state = .playing }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.state = .finished }
        deactivateAudioSession()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            UIAccessibility.post(notification: .announcement, argument: "Description complete. Swipe forward to reflect.")
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.state = .paused }
        UIAccessibility.post(notification: .announcement, argument: "Paused")
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.state = .playing }
        UIAccessibility.post(notification: .announcement, argument: "Resumed")
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.state = .idle }
        deactivateAudioSession()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        guard totalCharacters > 0 else { return }
        // Character ranges are relative to the current utterance, which may start at
        // `speakingFromOffset` inside the full text.
        let absolutePosition = speakingFromOffset + characterRange.location + characterRange.length
        currentCharacterPosition = absolutePosition
        DispatchQueue.main.async {
            self.progress = Double(absolutePosition) / Double(self.totalCharacters)
            self.wordBeatCount += 1
        }
    }
}
