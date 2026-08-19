import XCTest
import UIKit
@testable import PainelFinanceiro

final class AppPaletteTests: XCTestCase {
    func test_allColorSetsResolveInAppBundle() {
        let names = [
            "Ink", "Paper", "PaperDim", "TextPrimary", "TextDim", "Line",
            "OK", "OKBackground", "Alert", "AlertBackground", "Gold", "GoldBackground",
        ]
        for name in names {
            XCTAssertNotNil(
                UIColor(named: name, in: .main, compatibleWith: nil),
                "Color set '\(name)' not found in the app bundle"
            )
        }
    }
}
