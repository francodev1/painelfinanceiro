import XCTest
@testable import PainelFinanceiro

@MainActor
final class TransactionsViewModelTests: XCTestCase {
    private func makeTransaction(description: String, category: String) -> Transaction {
        Transaction(id: UUID(), householdId: UUID(), date: "2026-08-01", description: description, category: category, paymentMethod: "Pix", type: .variable, value: 10, paid: false, createdBy: nil, createdAt: "")
    }

    func test_load_populatesTransactionsFromRepository() async {
        let mock = TransactionRepositoryMock()
        mock.transactionsToReturn = [makeTransaction(description: "Mercado", category: "Alimentação")]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)

        await viewModel.load()

        XCTAssertEqual(viewModel.transactions.count, 1)
        XCTAssertEqual(mock.fetchCalls.first?.from, "2026-08-01")
        XCTAssertEqual(mock.fetchCalls.first?.to, "2026-09-01")
    }

    func test_filteredTransactions_appliesSearchText() async {
        let mock = TransactionRepositoryMock()
        mock.transactionsToReturn = [makeTransaction(description: "Mercado", category: "Alimentação"), makeTransaction(description: "Aluguel", category: "Moradia")]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        viewModel.searchText = "merc"

        XCTAssertEqual(viewModel.filteredTransactions.map(\.description), ["Mercado"])
    }

    func test_filteredTransactions_appliesCategoryFilter() async {
        let mock = TransactionRepositoryMock()
        mock.transactionsToReturn = [makeTransaction(description: "Mercado", category: "Alimentação"), makeTransaction(description: "Aluguel", category: "Moradia")]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        viewModel.categoryFilter = "Moradia"

        XCTAssertEqual(viewModel.filteredTransactions.map(\.description), ["Aluguel"])
    }

    func test_goToNextMonth_whenLoadFails_rollsMonthBack() async {
        let mock = TransactionRepositoryMock()
        mock.fetchError = StubError(errorDescription: "network error")
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)

        await viewModel.goToNextMonth()

        XCTAssertEqual(viewModel.month, "2026-08")
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func test_goToPreviousMonth_whenLoadSucceeds_keepsNewMonth() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)

        await viewModel.goToPreviousMonth()

        XCTAssertEqual(viewModel.month, "2026-07")
        XCTAssertNil(viewModel.errorMessage)
    }

    func test_togglePaid_callsSetPaidAndReloads() async {
        let mock = TransactionRepositoryMock()
        let transaction = makeTransaction(description: "Mercado", category: "Alimentação")
        mock.transactionsToReturn = [transaction]
        let householdId = UUID()
        let viewModel = TransactionsViewModel(householdId: householdId, month: "2026-08", repository: mock)
        await viewModel.load()

        await viewModel.togglePaid(transaction)

        XCTAssertEqual(mock.setPaidCalls.first?.id, transaction.id)
        XCTAssertEqual(mock.setPaidCalls.first?.householdId, householdId)
        XCTAssertEqual(mock.setPaidCalls.first?.paid, true)
        XCTAssertEqual(mock.fetchCalls.count, 2)
    }

    func test_delete_callsDeleteTransactionAndReloads() async {
        let mock = TransactionRepositoryMock()
        let transaction = makeTransaction(description: "Mercado", category: "Alimentação")
        mock.transactionsToReturn = [transaction]
        let householdId = UUID()
        let viewModel = TransactionsViewModel(householdId: householdId, month: "2026-08", repository: mock)
        await viewModel.load()

        await viewModel.delete(transaction)

        XCTAssertEqual(mock.deleteCalls.count, 1)
        XCTAssertEqual(mock.deleteCalls.first?.id, transaction.id)
        XCTAssertEqual(mock.deleteCalls.first?.householdId, householdId)
        XCTAssertEqual(mock.fetchCalls.count, 2)
    }
}
