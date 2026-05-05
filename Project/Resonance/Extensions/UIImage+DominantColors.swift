import UIKit
import SwiftUI

extension UIImage {
    /// Returns up to `count` visually distinct dominant colors by downsampling
    /// the image and using greedy farthest-point sampling.
    /// Always call off the main thread — involves pixel reads.
    func dominantColors(count: Int = 4) -> [Color] {
        guard let cgImage = cgImage else { return [.gray] }

        // Downsample to 50×50 — fast and retains enough color information
        let side = 50
        var raw = [UInt8](repeating: 0, count: side * side * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &raw,
            width: side, height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return [.gray] }

        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))

        // Collect every-other pixel (625 samples at most)
        var pixels: [(r: Float, g: Float, b: Float)] = []
        pixels.reserveCapacity((side * side) / 4)
        for row in stride(from: 0, to: side, by: 2) {
            for col in stride(from: 0, to: side, by: 2) {
                let i = (row * side + col) * 4
                guard raw[i + 3] > 127 else { continue } // skip transparent
                pixels.append((
                    r: Float(raw[i])     / 255,
                    g: Float(raw[i + 1]) / 255,
                    b: Float(raw[i + 2]) / 255
                ))
            }
        }
        guard !pixels.isEmpty else { return [.gray] }

        return greedyDistinct(pixels, count: count)
            .map { Color(red: Double($0.r), green: Double($0.g), blue: Double($0.b)) }
    }

    // MARK: - Greedy farthest-point sampling

    private func greedyDistinct(
        _ pixels: [(r: Float, g: Float, b: Float)],
        count: Int
    ) -> [(r: Float, g: Float, b: Float)] {
        var result: [(r: Float, g: Float, b: Float)] = []
        // Seed with a roughly central pixel (index at 40% to bias toward subject)
        var pool = pixels
        result.append(pool[Int(Float(pool.count) * 0.4)])

        while result.count < count && !pool.isEmpty {
            // Pick the pixel that is farthest from all already-chosen colors
            guard let farthest = pool.max(by: { minSqDist($0, result) < minSqDist($1, result) })
            else { break }
            result.append(farthest)
            // Remove near-duplicates (sq-dist < 0.02 ≈ ~14% per channel) to improve variety
            pool = pool.filter { minSqDist($0, [farthest]) > 0.02 }
        }
        return result
    }

    private func minSqDist(
        _ p: (r: Float, g: Float, b: Float),
        _ set: [(r: Float, g: Float, b: Float)]
    ) -> Float {
        set.lazy.map { c in
            (p.r - c.r) * (p.r - c.r) +
            (p.g - c.g) * (p.g - c.g) +
            (p.b - c.b) * (p.b - c.b)
        }.min() ?? Float.infinity
    }
}
