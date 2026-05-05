import SwiftUI

@main
struct ResonanceApp: App {
    @State private var navigation = AppNavigationPath()
    @State private var viewModel = ArtworkSelectionViewModel()

    var body: some Scene {
        WindowGroup {
            RootView(navigation: navigation, viewModel: viewModel)
                .resonanceTypography()
                .onOpenURL { url in
                    guard url.scheme == "resonance",
                          url.host == "artwork",
                          let id = url.pathComponents.dropFirst().first else { return }
                    let artworks = DataService.loadArtworks()
                    guard let artwork = artworks.first(where: { $0.id == id }) else { return }
                    navigation.popToRoot()
                    navigation.push(.lensSelection(artwork))
                }
        }
    }
}
