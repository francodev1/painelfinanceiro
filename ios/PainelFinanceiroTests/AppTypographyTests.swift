import XCTest
@testable import PainelFinanceiro

final class AppTypographyTests: XCTestCase {
    func test_serifFontName_isGeorgia() {
        XCTAssertEqual(AppTypography.serifFontName, "Georgia")
    }
}
