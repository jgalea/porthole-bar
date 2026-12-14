import AppKit
import SwiftUI

enum Palette {
    static let good = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(srgbRed: 0.18, green: 0.56, blue: 0.31, alpha: 1) : NSColor(srgbRed: 0.12, green: 0.48, blue: 0.24, alpha: 1) })
    static let bad = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(srgbRed: 0.78, green: 0.24, blue: 0.20, alpha: 1) : NSColor(srgbRed: 0.70, green: 0.15, blue: 0.12, alpha: 1) })
    static let neutral = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.40, alpha: 1) : NSColor(white: 0.42, alpha: 1) })
    static let alertFill = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(srgbRed: 0.29, green: 0.12, blue: 0.11, alpha: 1) : NSColor(srgbRed: 0.98, green: 0.89, blue: 0.88, alpha: 1) })
    static let alertText = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(srgbRed: 1.0, green: 0.78, blue: 0.74, alpha: 1) : NSColor(srgbRed: 0.45, green: 0.09, blue: 0.07, alpha: 1) })

    static func color(for tone: Tone) -> Color {
        switch tone {
        case .good: good
        case .bad: bad
        case .neutral: neutral
        }
    }
}

private extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
}
