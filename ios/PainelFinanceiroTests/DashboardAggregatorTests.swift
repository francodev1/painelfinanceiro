import XCTest
@testable import PainelFinanceiro

final class DashboardAggregatorTests: XCTestCase {
    private func makeTransaction(date: String, category: String, value: Double) -> Transaction {
        Transaction(id: UUID(), householdId: UUID(), date: date, description: "x", category: category, paymentMethod: "Pix", type: .variable, value: value, paid: false, createdBy: nil, createdAt: "")
    }

    func test_compute_sumsTotalSpentFromMonthTransactions() {
        let month = [makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100), makeTransaction(date: "2026-08-10", category: "Lazer", value: 50)]
        let summary = DashboardAggregator.compute(monthTransactions: month, rangeTransactions: [], month: "2026-08")
        XCTAssertEqual(summary.totalSpent, 150)
    }

    func test_compute_groupsByCategoryDescending() {
        let month = [
            makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100),
            makeTransaction(date: "2026-08-06", category: "Alimentação", value: 50),
            makeTransaction(date: "2026-08-10", category: "Lazer", value: 200),
        ]
        let summary = DashboardAggregator.compute(monthTransactions: month, rangeTransactions: [], month: "2026-08")
        XCTAssertEqual(summary.byCategory, [
            CategoryTotal(name: "Lazer", value: 200),
            CategoryTotal(name: "Alimentação", value: 150),
        ])
    }

    func test_compute_last6_hasSixEntriesEndingAtGivenMonth() {
        let range = [makeTransaction(date: "2026-03-10", category: "Outros", value: 10), makeTransaction(date: "2026-08-01", category: "Outros", value: 20)]
        let summary = DashboardAggregator.compute(monthTransactions: [], rangeTransactions: range, month: "2026-08")
        XCTAssertEqual(summary.last6.map(\.month), ["2026-03", "2026-04", "2026-05", "2026-06", "2026-07", "2026-08"])
        XCTAssertEqual(summary.last6.first?.value, 10)
        XCTAssertEqual(summary.last6.last?.value, 20)
    }

    func test_shiftMonth_wrapsAcrossYearBoundary() {
        XCTAssertEqual(DashboardAggregator.shiftMonth("2026-01", by: -1), "2025-12")
        XCTAssertEqual(DashboardAggregator.shiftMonth("2026-12", by: 1), "2027-01")
        XCTAssertEqual(DashboardAggregator.shiftMonth("2026-08", by: -5), "2026-03")
    }
}
