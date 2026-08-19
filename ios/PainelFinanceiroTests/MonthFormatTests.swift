import XCTest
@testable import PainelFinanceiro

final class MonthFormatTests: XCTestCase {
    func test_label_formatsPortugueseMonthAndYear() {
        XCTAssertEqual(MonthFormat.label(for: "2026-08"), "Agosto de 2026")
        XCTAssertEqual(MonthFormat.label(for: "2026-01"), "Janeiro de 2026")
    }
}
