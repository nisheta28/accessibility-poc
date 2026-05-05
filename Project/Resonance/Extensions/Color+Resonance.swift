import SwiftUI
import UIKit

extension Color {
    /// Adjusts saturation and brightness of a Color.
    func adjust(saturation: Double, brightness: Double) -> Color {
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        
        guard UIColor(self).getHue(&h, saturation: &s, brightness: &b, alpha: &a) else {
            return self
        }
        
        return Color(
            hue: Double(h),
            saturation: min(1.0, Double(s) * saturation),
            brightness: min(1.0, Double(b) * brightness),
            opacity: Double(a)
        )
    }
}
