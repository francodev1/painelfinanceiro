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
