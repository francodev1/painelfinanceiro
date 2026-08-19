import XCTest
@testable import PainelFinanceiro

@MainActor
final class DashboardViewModelTests: XCTestCase {
    private func makeTransaction(date: String, category: String, value: Double) -> Transaction {
        Transaction(id: UUID(), householdId: UUID(), date: date, description: "x", category: category, paymentMethod: "Pix", type: .variable, value: value, paid: false, createdBy: nil, createdAt: "")
    }

    func test_load_populatesSummaryIncomeAndTotals() async {
        let transactionMock = TransactionRepositoryMock()
        transactionMock.transactionsToReturn = [makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100)]
        let dashboardMock = DashboardRepositoryMock()
        dashboardMock.incomeToReturn = 5000
        dashboardMock.totalCardInvoicesToReturn = 300
        dashboardMock.totalDebtsToReturn = 1200

        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)
        await viewModel.load()

        XCTAssertEqual(viewModel.income, 5000)
        XCTAssertEqual(viewModel.summary.totalSpent, 100)
        XCTAssertEqual(viewModel.totalInvoices, 300)
        XCTAssertEqual(viewModel.totalDebts, 1200)
        XCTAssertNil(viewModel.errorMessage)
    }

    func test_goToPreviousMonth_updatesMonthAndReloads() async {
        let transactionMock = TransactionRepositoryMock()
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)

        await viewModel.goToPreviousMonth()

        XCTAssertEqual(viewModel.month, "2026-07")
        XCTAssertFalse(transactionMock.fetchCalls.isEmpty)
    }

    func test_goToNextMonth_updatesMonthAndReloads() async {
        let transactionMock = TransactionRepositoryMock()
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)

        await viewModel.goToNextMonth()

        XCTAssertEqual(viewModel.month, "2026-09")
        XCTAssertFalse(transactionMock.fetchCalls.isEmpty)
    }

    func test_goToNextMonth_whenLoadFails_rollsMonthBack() async {
        let transactionMock = TransactionRepositoryMock()
        transactionMock.fetchError = StubError(errorDescription: "network error")
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)

        await viewModel.goToNextMonth()

        XCTAssertEqual(viewModel.month, "2026-08")
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func test_goToPreviousMonth_whenLoadFails_rollsMonthBack() async {
        let transactionMock = TransactionRepositoryMock()
        transactionMock.fetchError = StubError(errorDescription: "network error")
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)

        await viewModel.goToPreviousMonth()

        XCTAssertEqual(viewModel.month, "2026-08")
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func test_load_whenLaterCallFails_leavesPreviousStateUnchanged() async {
        let transactionMock = TransactionRepositoryMock()
        transactionMock.transactionsToReturn = [makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100)]
        let dashboardMock = DashboardRepositoryMock()
        dashboardMock.incomeToReturn = 5000
        dashboardMock.totalCardInvoicesToReturn = 300
        dashboardMock.totalDebtsToReturn = 1200

        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)
        await viewModel.load()

        let previousIncomeText = viewModel.incomeText
        let previousSummary = viewModel.summary
        let previousTotalInvoices = viewModel.totalInvoices
        let previousTotalDebts = viewModel.totalDebts

        // Simulate moving to a new month where income/transactions succeed but a later call fails.
        dashboardMock.incomeToReturn = 9000
        transactionMock.transactionsToReturn = [makeTransaction(date: "2026-09-05", category: "Lazer", value: 50)]
        transactionMock.fetchError = StubError(errorDescription: "network error")

        await viewModel.load()

        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.incomeText, previousIncomeText)
        XCTAssertEqual(viewModel.summary.totalSpent, previousSummary.totalSpent)
        XCTAssertEqual(viewModel.totalInvoices, previousTotalInvoices)
        XCTAssertEqual(viewModel.totalDebts, previousTotalDebts)
    }

    func test_saveIncome_callsRepositoryWithParsedValue() async {
        let transactionMock = TransactionRepositoryMock()
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)
        viewModel.setIncomeText("5000")

        await viewModel.saveIncome()

        XCTAssertEqual(dashboardMock.saveIncomeCalls.first?.income, 5000)
        XCTAssertEqual(dashboardMock.saveIncomeCalls.first?.month, "2026-08")
    }
}
