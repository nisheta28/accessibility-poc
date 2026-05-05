import SwiftUI
import UIKit

struct ArtworkSelectionView: View {
    let viewModel: ArtworkSelectionViewModel
    let namespace: Namespace.ID

    @Environment(AppNavigationPath.self) private var navigation

    @State private var showQRScanner = false
    @AccessibilityFocusState private var scanButtonFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                scanButton
                    .padding(.top, 8)
                    .padding(.bottom, 16)

                VStack(spacing: 16) {
                    ForEach(viewModel.artworks) { artwork in
                        ArtworkCardView(artwork: artwork, namespace: namespace) {
                            navigation.push(.lensSelection(artwork))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
        }
        .navigationTitle("Select an Artwork")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showQRScanner) {
            QRScanView(artworks: viewModel.artworks) { artwork in
                showQRScanner = false
                navigation.push(.lensSelection(artwork))
            }
        }
        .onAppear {
            UIAccessibility.post(notification: .screenChanged, argument: nil)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(100))
                scanButtonFocused = true
            }
        }
    }

    // MARK: - Scan Button

    private var scanButton: some View {
        Button {
            showQRScanner = true
        } label: {
            Label("Scan Artwork", systemImage: "qrcode.viewfinder")
                .font(.resonanceTitle3)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 56)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: ArtworkCardView.cornerRadius))
        .controlSize(.large)
        .accessibilityFocused($scanButtonFocused)
        .accessibilityLabel("Scan artwork")
        .accessibilityHint("Opens camera to scan a QR code next to the artwork")
        .accessibilityAddTraits(.isButton)
    }
}
