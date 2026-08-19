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

    func test_togglePaid_callsSetPaidAndReloads() async {
        let mock = TransactionRepositoryMock()
        let transaction = makeTransaction(description: "Mercado", category: "Alimentação")
        mock.transactionsToReturn = [transaction]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        await viewModel.togglePaid(transaction)

        XCTAssertEqual(mock.setPaidCalls.first?.id, transaction.id)
        XCTAssertEqual(mock.setPaidCalls.first?.paid, true)
        XCTAssertEqual(mock.fetchCalls.count, 2)
    }

    func test_delete_callsDeleteTransactionAndReloads() async {
        let mock = TransactionRepositoryMock()
        let transaction = makeTransaction(description: "Mercado", category: "Alimentação")
        mock.transactionsToReturn = [transaction]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        await viewModel.delete(transaction)

        XCTAssertEqual(mock.deleteCalls, [transaction.id])
        XCTAssertEqual(mock.fetchCalls.count, 2)
    }
}
