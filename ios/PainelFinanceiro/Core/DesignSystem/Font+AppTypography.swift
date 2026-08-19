import SwiftUI

enum AppTypography {
    static let serifFontName = "Georgia"

    static func serif(size: CGFloat) -> Font {
        .custom(serifFontName, size: size)
    }

    static func mono(size: CGFloat) -> Font {
        .system(size: size, design: .monospaced).monospacedDigit()
    }
}
