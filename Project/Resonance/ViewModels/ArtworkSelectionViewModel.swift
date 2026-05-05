import Foundation

@Observable
final class ArtworkSelectionViewModel {
    let artworks: [Artwork]

    init() {
        artworks = DataService.loadArtworks()
    }

    func artwork(for id: String) -> Artwork? {
        artworks.first { $0.id == id }
    }
}
