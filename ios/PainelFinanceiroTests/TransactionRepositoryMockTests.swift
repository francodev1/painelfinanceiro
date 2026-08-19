import XCTest
@testable import PainelFinanceiro

final class TransactionRepositoryMockTests: XCTestCase {
    func test_fetchTransactions_recordsCallAndReturnsStubbedValue() async throws {
        let mock = TransactionRepositoryMock()
        let stub = Transaction(id: UUID(), householdId: UUID(), date: "2026-08-01", description: "Mercado", category: "Alimentação", paymentMethod: "Pix", type: .variable, value: 100, paid: false, createdBy: nil, createdAt: "")
        mock.transactionsToReturn = [stub]

        let result = try await mock.fetchTransactions(householdId: UUID(), from: "2026-08-01", to: "2026-09-01")

        XCTAssertEqual(result, [stub])
        XCTAssertEqual(mock.fetchCalls.first?.from, "2026-08-01")
        XCTAssertEqual(mock.fetchCalls.first?.to, "2026-09-01")
    }

    func test_createTransaction_success_recordsCallAndReturnsTransaction() async throws {
        let mock = TransactionRepositoryMock()
        let householdId = UUID()
        let userId = UUID()

        let result = try await mock.createTransaction(householdId: householdId, createdBy: userId, date: "2026-08-01", description: "Aluguel", category: "Moradia", paymentMethod: "Débito", type: .fixed, value: 1500)

        XCTAssertEqual(result.description, "Aluguel")
        XCTAssertEqual(mock.createCalls.first?.description, "Aluguel")
        XCTAssertEqual(mock.createCalls.first?.value, 1500)
    }

    func test_deleteTransaction_recordsCall() async throws {
        let mock = TransactionRepositoryMock()
        let id = UUID()
        let householdId = UUID()

        try await mock.deleteTransaction(id: id, householdId: householdId)

        XCTAssertEqual(mock.deleteCalls.count, 1)
        XCTAssertEqual(mock.deleteCalls.first?.id, id)
        XCTAssertEqual(mock.deleteCalls.first?.householdId, householdId)
    }
}
