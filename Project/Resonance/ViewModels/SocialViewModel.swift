import Foundation

@Observable
final class SocialViewModel {
    let artwork: Artwork

    var similarInterpretations: [Interpretation] {
        artwork.interpretations.filter { $0.tone == .similar }
    }

    var opposingInterpretations: [Interpretation] {
        artwork.interpretations.filter { $0.tone == .opposing }
    }

    var onAppearAnnouncement: String {
        "Community interpretations for \(artwork.title). \(similarInterpretations.count) similar, \(opposingInterpretations.count) opposing perspectives."
    }

    init(artwork: Artwork) {
        self.artwork = artwork
    }
}
