import SwiftUI

struct RootView: View {
    @Bindable var navigation: AppNavigationPath
    var viewModel: ArtworkSelectionViewModel
    
    @Namespace private var artworkNamespace

    var body: some View {
        NavigationStack(path: $navigation.destinations) {
            ArtworkSelectionView(viewModel: viewModel, namespace: artworkNamespace)
                .navigationDestination(for: AppDestination.self) { destination in
                    switch destination {
                    case .lensSelection(let artwork):
                        LensSelectionView(artwork: artwork, namespace: artworkNamespace)
                    case .audioPlayback(let artwork, let lens):
                        AudioPlaybackView(artwork: artwork, lens: lens)
                    case .reflection(let artwork):
                        ReflectionView(artwork: artwork)
                    case .social(let artwork):
                        SocialInterpretationsView(artwork: artwork)
                    }
                }
        }
        .environment(navigation)
    }
}
