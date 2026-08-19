import XCTest
@testable import PainelFinanceiro

final class MonthFormatTests: XCTestCase {
    func test_label_formatsPortugueseMonthAndYear() {
        XCTAssertEqual(MonthFormat.label(for: "2026-08"), "Agosto de 2026")
        XCTAssertEqual(MonthFormat.label(for: "2026-01"), "Janeiro de 2026")
    }

    func test_shortLabel_abbreviatesMonthToThreeLetters() {
        XCTAssertEqual(MonthFormat.shortLabel(for: "2026-08"), "Ago")
        XCTAssertEqual(MonthFormat.shortLabel(for: "2026-01"), "Jan")
        XCTAssertEqual(MonthFormat.shortLabel(for: "2026-03"), "Mar")
    }

    func test_today_returnsUTCCalendarDateString() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let components = calendar.dateComponents([.year, .month, .day], from: Date())
        let expected = String(format: "%04d-%02d-%02d", components.year!, components.month!, components.day!)

        XCTAssertEqual(MonthFormat.today(), expected)
    }
}
