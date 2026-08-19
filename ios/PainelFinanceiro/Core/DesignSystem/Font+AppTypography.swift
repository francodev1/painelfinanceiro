import SwiftUI

enum AppTypography {
    static let serifFontName = "Georgia"

    static func serif(size: CGFloat) -> Font {
        .custom(serifFontName, size: size)
    }

    /// Monospaced-digit text that scales with the user's Dynamic Type setting.
    /// Takes a `Font.TextStyle` rather than a fixed point size so monetary and
    /// numeric values honour the system text-size preference, the way
    /// ``serif(size:)`` already does via `Font.custom(_:size:)`.
    static func mono(_ style: Font.TextStyle = .body) -> Font {
        .system(style, design: .monospaced).monospacedDigit()
    }
}
