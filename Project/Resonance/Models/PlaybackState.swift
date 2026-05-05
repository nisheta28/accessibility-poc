enum PlaybackState: Equatable {
    case idle
    case playing
    case paused
    case finished

    var isActive: Bool {
        self == .playing || self == .paused
    }
}
