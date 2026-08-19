import XCTest
import UIKit
@testable import PainelFinanceiro

final class AppPaletteTests: XCTestCase {
    func test_allColorSetsResolveInAppBundle() {
        let names = [
            "Ink", "OnInk", "Paper", "PaperDim", "Surface", "TextPrimary", "TextDim", "Line",
            "OK", "OKBackground", "Alert", "AlertBackground", "Gold", "GoldBackground",
        ]
        for name in names {
            XCTAssertNotNil(
                UIColor(named: name, in: .main, compatibleWith: nil),
                "Color set '\(name)' not found in the app bundle"
            )
        }
    }

    // MARK: - Contrast regression guards

    func test_inkContrastsWithPaperInBothAppearances() throws {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let ratio = try contrastRatio(between: "Ink", and: "Paper", style: style)
            XCTAssertGreaterThanOrEqual(
                ratio, 3.0,
                "Ink on Paper is \(String(format: "%.2f", ratio)):1 in \(describe(style)) mode; needs >= 3.0:1 "
                    + "(Ink is used as the tab-bar tint against a Paper-like background)"
            )
        }
    }

    func test_onInkContrastsWithInkInBothAppearances() throws {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let ratio = try contrastRatio(between: "OnInk", and: "Ink", style: style)
            XCTAssertGreaterThanOrEqual(
                ratio, 4.5,
                "OnInk on Ink is \(String(format: "%.2f", ratio)):1 in \(describe(style)) mode; needs >= 4.5:1 "
                    + "(OnInk is the label color on Ink-filled buttons)"
            )
        }
    }

    // MARK: - WCAG helpers

    private func contrastRatio(
        between first: String,
        and second: String,
        style: UIUserInterfaceStyle,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> CGFloat {
        let traits = UITraitCollection(userInterfaceStyle: style)
        let lhs = try XCTUnwrap(
            UIColor(named: first, in: .main, compatibleWith: traits),
            "Color set '\(first)' not found in the app bundle",
            file: file, line: line
        )
        let rhs = try XCTUnwrap(
            UIColor(named: second, in: .main, compatibleWith: traits),
            "Color set '\(second)' not found in the app bundle",
            file: file, line: line
        )
        // `compatibleWith:` still hands back a dynamic color, and `getRed` would resolve it
        // against `UITraitCollection.current` (always light in the test host). Resolve
        // explicitly so the dark-appearance values are the ones actually measured.
        let l1 = try relativeLuminance(of: lhs.resolvedColor(with: traits), file: file, line: line)
        let l2 = try relativeLuminance(of: rhs.resolvedColor(with: traits), file: file, line: line)
        return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
    }

    private func relativeLuminance(
        of color: UIColor,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> CGFloat {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        let didResolve = color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        XCTAssertTrue(didResolve, "Could not extract sRGB components from \(color)", file: file, line: line)
        return 0.2126 * linearize(red) + 0.7152 * linearize(green) + 0.0722 * linearize(blue)
    }

    private func linearize(_ channel: CGFloat) -> CGFloat {
        channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }

    private func describe(_ style: UIUserInterfaceStyle) -> String {
        style == .dark ? "dark" : "light"
    }
}
