import UIKit

@Observable
final class LensSelectionViewModel {
    let artwork: Artwork
    var selectedLens: LensType?

    var canContinue: Bool { selectedLens != nil }

    init(artwork: Artwork) {
        self.artwork = artwork
    }

    func selectLens(_ lens: LensType) {
        selectedLens = lens
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
