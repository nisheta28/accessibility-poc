import SwiftUI

enum AppDestination: Hashable {
    case lensSelection(Artwork)
    case audioPlayback(Artwork, LensType)
    case reflection(Artwork)
    case social(Artwork)
}

@Observable
final class AppNavigationPath {
    var destinations: [AppDestination] = []

    func push(_ destination: AppDestination) {
        destinations.append(destination)
    }

    func pop() {
        guard !destinations.isEmpty else { return }
        destinations.removeLast()
    }

    func popToRoot() {
        destinations.removeAll()
    }
}
