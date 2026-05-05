import SwiftUI
import UIKit

/// Transparent UIKit-backed overlay with three tap zones:
///
/// Zone layout (fractions of width):
///   Left edge  0 – 0.22  → double tap = skip back 10s, hold = fast rewind
///   Center  0.22 – 0.78  → single tap = play/pause, hold = fast seek in direction
///   Right edge 0.78 – 1  → double tap = skip forward 10s, hold = fast forward
///
/// Long press + drag anywhere transitions into scrub mode.
/// VoiceOver users never interact with this layer.
struct PlaybackGestureOverlay: UIViewRepresentable {
    var currentProgress: Double

    let onSingleTap: () -> Void
    let onSeekBackward: () -> Void
    let onSeekForward: () -> Void
    let onScrubBegan: () -> Void
    let onScrubChanged: (Double) -> Void
    let onScrubEnded: (Double) -> Void
    let onFastForwardBegan: () -> Void
    let onFastRewindBegan: () -> Void
    let onFastSeekEnded: () -> Void

    /// Fraction of width reserved as left/right edge skip zones (each side).
    private let edgeFraction: CGFloat = 0.22

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onSingleTap: onSingleTap,
            onSeekBackward: onSeekBackward,
            onSeekForward: onSeekForward,
            onScrubBegan: onScrubBegan,
            onScrubChanged: onScrubChanged,
            onScrubEnded: onScrubEnded,
            onFastForwardBegan: onFastForwardBegan,
            onFastRewindBegan: onFastRewindBegan,
            onFastSeekEnded: onFastSeekEnded,
            currentProgress: currentProgress,
            edgeFraction: edgeFraction
        )
    }

    func makeUIView(context: Context) -> UIView {
        let view = PassthroughView()
        let c = context.coordinator

        // Double tap fires only in edge zones (skip back / skip forward)
        let doubleTap = UITapGestureRecognizer(
            target: c, action: #selector(Coordinator.handleDoubleTap(_:))
        )
        doubleTap.numberOfTapsRequired = 2

        // Single tap fires only in center zone (play / pause)
        let singleTap = UITapGestureRecognizer(
            target: c, action: #selector(Coordinator.handleSingleTap(_:))
        )
        singleTap.numberOfTapsRequired = 1
        singleTap.require(toFail: doubleTap)

        // Long press: hold = fast seek; drag = scrub
        let longPress = UILongPressGestureRecognizer(
            target: c, action: #selector(Coordinator.handleLongPress(_:))
        )
        longPress.minimumPressDuration = 0.4
        longPress.allowableMovement = CGFloat.infinity

        view.addGestureRecognizer(doubleTap)
        view.addGestureRecognizer(singleTap)
        view.addGestureRecognizer(longPress)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.currentProgress = currentProgress
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject {
        var currentProgress: Double
        private let onSingleTap: () -> Void
        private let onSeekBackward: () -> Void
        private let onSeekForward: () -> Void
        private let onScrubBegan: () -> Void
        private let onScrubChanged: (Double) -> Void
        private let onScrubEnded: (Double) -> Void
        private let onFastForwardBegan: () -> Void
        private let onFastRewindBegan: () -> Void
        private let onFastSeekEnded: () -> Void
        private let edgeFraction: CGFloat

        private var longPressStartLocation: CGPoint = .zero
        private var longPressIsScrubbingMode: Bool = false
        private var longPressIsRightSide: Bool = false
        private let scrubThreshold: CGFloat = 14

        init(
            onSingleTap: @escaping () -> Void,
            onSeekBackward: @escaping () -> Void,
            onSeekForward: @escaping () -> Void,
            onScrubBegan: @escaping () -> Void,
            onScrubChanged: @escaping (Double) -> Void,
            onScrubEnded: @escaping (Double) -> Void,
            onFastForwardBegan: @escaping () -> Void,
            onFastRewindBegan: @escaping () -> Void,
            onFastSeekEnded: @escaping () -> Void,
            currentProgress: Double,
            edgeFraction: CGFloat
        ) {
            self.onSingleTap = onSingleTap
            self.onSeekBackward = onSeekBackward
            self.onSeekForward = onSeekForward
            self.onScrubBegan = onScrubBegan
            self.onScrubChanged = onScrubChanged
            self.onScrubEnded = onScrubEnded
            self.onFastForwardBegan = onFastForwardBegan
            self.onFastRewindBegan = onFastRewindBegan
            self.onFastSeekEnded = onFastSeekEnded
            self.currentProgress = currentProgress
            self.edgeFraction = edgeFraction
        }

        /// Single tap: fires play/pause only in the center zone.
        @objc func handleSingleTap(_ r: UITapGestureRecognizer) {
            guard let view = r.view else { return }
            let x = r.location(in: view).x
            let w = view.bounds.width
            guard x > w * edgeFraction && x < w * (1 - edgeFraction) else { return }
            onSingleTap()
        }

        /// Double tap: fires skip only in the edge zones.
        @objc func handleDoubleTap(_ r: UITapGestureRecognizer) {
            guard let view = r.view else { return }
            let x = r.location(in: view).x
            let w = view.bounds.width
            if x < w * edgeFraction {
                onSeekBackward()
            } else if x > w * (1 - edgeFraction) {
                onSeekForward()
            }
            // Double tap in center: ignored (single tap handles center)
        }

        @objc func handleLongPress(_ r: UILongPressGestureRecognizer) {
            guard let view = r.view else { return }
            let location = r.location(in: view)
            let progress = max(0, min(1, Double(location.x / view.bounds.width)))

            switch r.state {
            case .began:
                longPressStartLocation = location
                longPressIsScrubbingMode = false
                longPressIsRightSide = location.x > view.bounds.width / 2
                if longPressIsRightSide {
                    onFastForwardBegan()
                } else {
                    onFastRewindBegan()
                }

            case .changed:
                let dx = abs(location.x - longPressStartLocation.x)
                let dy = abs(location.y - longPressStartLocation.y)
                if !longPressIsScrubbingMode && max(dx, dy) > scrubThreshold {
                    longPressIsScrubbingMode = true
                    onFastSeekEnded()
                    onScrubBegan()
                }
                if longPressIsScrubbingMode {
                    onScrubChanged(progress)
                }

            case .ended, .cancelled:
                if longPressIsScrubbingMode {
                    onScrubEnded(progress)
                } else {
                    onFastSeekEnded()
                }
                longPressIsScrubbingMode = false

            default:
                break
            }
        }
    }
}

// MARK: - PassthroughView

private final class PassthroughView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }
    required init?(coder: NSCoder) { super.init(coder: coder) }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit == self ? self : hit
    }
}
