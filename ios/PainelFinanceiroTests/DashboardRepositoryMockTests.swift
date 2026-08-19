import XCTest
@testable import PainelFinanceiro

final class DashboardRepositoryMockTests: XCTestCase {
    func test_fetchIncome_returnsConfiguredValue() async throws {
        let mock = DashboardRepositoryMock()
        mock.incomeToReturn = 5000
        let result = try await mock.fetchIncome(householdId: UUID(), month: "2026-08")
        XCTAssertEqual(result, 5000)
    }

    func test_saveIncome_recordsCall() async throws {
        let mock = DashboardRepositoryMock()
        try await mock.saveIncome(householdId: UUID(), month: "2026-08", income: 5000)
        XCTAssertEqual(mock.saveIncomeCalls.first?.month, "2026-08")
        XCTAssertEqual(mock.saveIncomeCalls.first?.income, 5000)
    }
}
