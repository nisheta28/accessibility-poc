import AVFoundation
import UIKit

final class RecordingManager: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var permissionGranted = false

    private var audioRecorder: AVAudioRecorder?

    private var recordingURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("resonance_reflection.m4a")
    }

    override init() {
        super.init()
        checkPermission()
    }

    // MARK: - Permission

    func checkPermission() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                self?.permissionGranted = granted
            }
        }
    }

    // MARK: - Recording

    func startRecording() {
        guard permissionGranted else {
            checkPermission()
            return
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .default)
        try? session.setActive(true)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        audioRecorder = try? AVAudioRecorder(url: recordingURL, settings: settings)
        audioRecorder?.record()
        isRecording = true

        UIAccessibility.post(notification: .announcement, argument: "Recording started")
    }

    func stopRecording() {
        audioRecorder?.stop()
        audioRecorder = nil
        isRecording = false

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        UIAccessibility.post(notification: .announcement, argument: "Recording saved")
    }
}
