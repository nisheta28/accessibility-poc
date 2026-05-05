import Foundation

@Observable
final class ReflectionViewModel {
    var reflectionText: String = ""
    let recordingManager = RecordingManager()

    var isRecording: Bool { recordingManager.isRecording }

    var recordButtonLabel: String {
        isRecording ? "Stop recording" : "Record voice reflection"
    }

    var recordButtonHint: String {
        isRecording ? "Double-tap to stop recording" : "Double-tap to record your voice"
    }

    func toggleRecording() {
        if recordingManager.isRecording {
            recordingManager.stopRecording()
        } else {
            recordingManager.startRecording()
        }
    }
}
