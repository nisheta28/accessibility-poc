import SwiftUI
import UIKit

/// Full-screen animated gradient background derived from artwork dominant colors.
///
/// iOS 18+: MeshGradient with animated control points.
/// iOS 17:  Blurred colored circles composited with drawingGroup().
///
/// Audio reactivity:
///   - `isAnimating` true → blobs orbit at full amplitude; false → they drift to center.
///   - On appear, amplitude ramps from 0 → 1 over ~1.5 s (no jarring jump).
///   - Each `wordBeat` increment fires a brief orbit-radius pulse, so the
///     background visibly "breathes" in sync with spoken words.
///
/// Reduce Motion: static linear gradient, no animation at all.
struct ArtworkGradientBackground: View {
    let colors: [Color]
    let isAnimating: Bool
    var wordBeat: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    /// 0 → blobs clustered at center; 1 → full orbit range.
    @State private var baseAmplitude: CGFloat = 0
    /// Brief spike added on each word boundary then decays to 0.
    @State private var beatAmplitude: CGFloat = 0

    private var amplitude: CGFloat { baseAmplitude + beatAmplitude }

    var body: some View {
        ZStack {
            if reduceMotion {
                staticGradient
            } else if #available(iOS 18, *) {
                meshLayer
            } else {
                blobLayer
            }
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion else { return }
            // Start from the right resting state immediately, then animate to playing state.
            baseAmplitude = 0
            if isAnimating {
                withAnimation(.easeOut(duration: 1.5)) { baseAmplitude = 1.0 }
            } else {
                withAnimation(.easeOut(duration: 1.0)) { baseAmplitude = 0.25 }
            }
        }
        .onChange(of: isAnimating) { _, playing in
            guard !reduceMotion else { return }
            withAnimation(playing
                ? .easeOut(duration: 1.5)
                : .easeInOut(duration: 0.9)
            ) {
                baseAmplitude = playing ? 1.0 : 0.25
            }
        }
        .onChange(of: wordBeat) { _, _ in
            guard !reduceMotion, isAnimating else { return }
            // Quick spike then spring back — gives the "breathing with speech" feel.
            withAnimation(.easeOut(duration: 0.10)) { beatAmplitude = 0.30 }
            withAnimation(.spring(duration: 0.55, bounce: 0.25).delay(0.10)) { beatAmplitude = 0 }
        }
    }

    // MARK: - Static fallback (Reduce Motion)

    private var staticGradient: some View {
        LinearGradient(
            colors: paddedColors(to: 2),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    // MARK: - iOS 18 MeshGradient

    @available(iOS 18, *)
    private var meshLayer: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isAnimating)) { tl in
            let phase = Float(tl.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: 14) / 14 * .pi * 2)
            MeshGradient(
                width: 3, height: 3,
                points: meshPoints(phase: phase),
                colors: meshColors,
                smoothsColors: true
            )
            .ignoresSafeArea()
        }
    }

    @available(iOS 18, *)
    private func meshPoints(phase: Float) -> [SIMD2<Float>] {
        let a = Float(amplitude) * 0.12
        return [
            [0, 0],
            [0.5 + a * sin(phase),        0],
            [1, 0],
            [0, 0.5 + a * cos(phase * 1.3)],
            [0.5 + a * sin(phase * 0.7),  0.5 + a * cos(phase * 0.9)],
            [1, 0.5 + a * sin(phase * 1.1)],
            [0, 1],
            [0.5 + a * cos(phase * 0.8),  1],
            [1, 1]
        ]
    }

    @available(iOS 18, *)
    private var meshColors: [Color] {
        let c = paddedColors(to: 4)
        return [
            c[0], c[1], c[1],
            c[0], c[2], c[1],
            c[3], c[3], c[2]
        ]
    }

    // MARK: - iOS 17 Blob layer

    private var blobLayer: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isAnimating)) { tl in
            let phase = tl.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: 12) / 12 * .pi * 2
            GeometryReader { geo in
                blobs(phase: phase, size: geo.size)
                    .ignoresSafeArea()
            }
            .ignoresSafeArea()
        }
    }

    private func blobs(phase: Double, size: CGSize) -> some View {
        let c = paddedColors(to: 4)
        let d = size.width * 1.1

        return ZStack {
            // Original solid base — keeps the vivid saturated look.
            c[0].ignoresSafeArea()

            ForEach(0..<4, id: \.self) { i in
                let offset = blobOffset(index: i, phase: phase, size: size)
                Circle()
                    .fill(c[i])
                    .opacity(0.88)
                    .frame(width: d, height: d)
                    .blur(radius: size.width * 0.18)
                    .offset(offset)
            }
        }
        .drawingGroup()
    }

    private func blobOffset(index: Int, phase: Double, size: CGSize) -> CGSize {
        let angle = phase + Double(index) * (.pi / 2)
        // amplitude scales orbit radius: 0 = blobs centered, 1 = full range.
        let rx = size.width  * 0.25 * amplitude
        let ry = size.height * 0.18 * amplitude
        return CGSize(
            width:  cos(angle + Double(index) * 0.5) * rx,
            height: sin(angle * 1.2 + Double(index) * 0.7) * ry
        )
    }

    // MARK: - Helpers

    private func paddedColors(to n: Int) -> [Color] {
        let base = colors.isEmpty ? [Color.accentColor] : colors
        // Boost saturation and brightness for a more "vibrant" look
        let vibrant = base.map { $0.adjust(saturation: 1.2, brightness: 1.1) }
        return vibrant + Array(repeating: vibrant.last!, count: max(0, n - vibrant.count))
    }
}
