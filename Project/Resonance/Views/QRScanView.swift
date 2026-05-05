import SwiftUI
import AVFoundation

struct QRScanView: View {
    let artworks: [Artwork]
    let onArtworkFound: (Artwork) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var scannerViewModel = QRScannerViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                QRCapturePreview(viewModel: scannerViewModel)
                    .ignoresSafeArea()
                    // Camera preview is purely visual; described by the parent container label
                    .accessibilityHidden(true)

                VStack {
                    Spacer()
                    Text("Point the camera at an artwork QR code")
                        .font(.resonanceSubheadlineBold)
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding()
                }
            }
            .accessibilityLabel("Camera viewfinder. Point at an artwork QR code to scan it.")
            .navigationTitle("Scan Artwork")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .accessibilityLabel("Cancel QR scan")
                        .accessibilityHint("Dismisses the camera and returns to artwork selection")
                }
            }
            .onAppear { scannerViewModel.start() }
            .onDisappear { scannerViewModel.stop() }
            .onChange(of: scannerViewModel.scannedCode) { _, code in
                let artworkID: String? = code.flatMap { raw in
                    if let url = URL(string: raw), url.scheme == "resonance", url.host == "artwork" {
                        return url.pathComponents.dropFirst().first
                    }
                    return raw
                }
                guard let artworkID, let artwork = artworks.first(where: { $0.id == artworkID }) else {
                    if scannerViewModel.scannedCode != nil {
                        UINotificationFeedbackGenerator().notificationOccurred(.error)
                        UIAccessibility.post(notification: .announcement, argument: "QR code not recognized. Please try again.")
                        scannerViewModel.scannedCode = nil
                    }
                    return
                }
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                UIAccessibility.post(notification: .announcement, argument: "Artwork recognized: \(artwork.title)")
                onArtworkFound(artwork)
            }
        }
    }
}

// MARK: - Scanner ViewModel

@Observable
final class QRScannerViewModel: NSObject {
    var scannedCode: String?

    let session = AVCaptureSession()
    private let metadataOutput = AVCaptureMetadataOutput()

    func start() {
        guard AVCaptureDevice.authorizationStatus(for: .video) != .denied else { return }

        Task.detached {
            do {
                guard let device = AVCaptureDevice.default(for: .video) else { return }
                let input = try AVCaptureDeviceInput(device: device)

                await MainActor.run {
                    self.session.beginConfiguration()
                    if self.session.canAddInput(input) { self.session.addInput(input) }
                    if self.session.canAddOutput(self.metadataOutput) {
                        self.session.addOutput(self.metadataOutput)
                        self.metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
                        self.metadataOutput.metadataObjectTypes = [.qr]
                    }
                    self.session.commitConfiguration()
                }

                self.session.startRunning()
            } catch {
                print("[QRScanner] Setup error: \(error)")
            }
        }
    }

    func stop() {
        if session.isRunning { session.stopRunning() }
    }
}

extension QRScannerViewModel: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard scannedCode == nil,
              let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = object.stringValue else { return }
        scannedCode = value
    }
}

// MARK: - Camera Preview (UIViewRepresentable)

struct QRCapturePreview: UIViewRepresentable {
    let viewModel: QRScannerViewModel

    func makeUIView(context: Context) -> PreviewView {
        PreviewView()
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = viewModel.session
        uiView.previewLayer.videoGravity = .resizeAspectFill
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
