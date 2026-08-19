import Foundation
import Observation

@MainActor
@Observable
final class DashboardViewModel {
    private(set) var month: String
    var incomeText: String = ""
    private(set) var summary = DashboardSummary(totalSpent: 0, byCategory: [], last6: [])
    private(set) var totalInvoices: Double = 0
    private(set) var totalDebts: Double = 0
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let householdId: UUID
    private let transactionRepository: TransactionRepositoring
    private let dashboardRepository: DashboardRepositoring

    init(householdId: UUID, month: String, transactionRepository: TransactionRepositoring, dashboardRepository: DashboardRepositoring) {
        self.householdId = householdId
        self.month = month
        self.transactionRepository = transactionRepository
        self.dashboardRepository = dashboardRepository
    }

    var income: Double {
        Double(incomeText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    var balance: Double {
        income - summary.totalSpent
    }

    func setIncomeText(_ text: String) {
        incomeText = text
    }

    func goToPreviousMonth() async {
        await go(by: -1)
    }

    func goToNextMonth() async {
        await go(by: 1)
    }

    /// Rolls the header back to the previous month when the load fails, so the
    /// month label never claims a month whose data was never fetched.
    private func go(by offset: Int) async {
        let previousMonth = month
        month = DashboardAggregator.shiftMonth(month, by: offset)
        await load()
        if errorMessage != nil {
            month = previousMonth
        }
    }

    func load() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let currentMonth = month
        let nextMonth = DashboardAggregator.shiftMonth(currentMonth, by: 1)
        let rangeStartMonth = DashboardAggregator.shiftMonth(currentMonth, by: -5)
        do {
            let fetchedIncome = try await dashboardRepository.fetchIncome(householdId: householdId, month: currentMonth)

            let monthTransactions = try await transactionRepository.fetchTransactions(
                householdId: householdId, from: "\(currentMonth)-01", to: "\(nextMonth)-01"
            )
            let rangeTransactions = try await transactionRepository.fetchTransactions(
                householdId: householdId, from: "\(rangeStartMonth)-01", to: "\(nextMonth)-01"
            )
            let fetchedSummary = DashboardAggregator.compute(monthTransactions: monthTransactions, rangeTransactions: rangeTransactions, month: currentMonth)

            let fetchedTotalInvoices = try await dashboardRepository.fetchTotalCardInvoices(householdId: householdId)
            let fetchedTotalDebts = try await dashboardRepository.fetchTotalDebts(householdId: householdId)

            incomeText = fetchedIncome > 0 ? String(fetchedIncome) : ""
            summary = fetchedSummary
            totalInvoices = fetchedTotalInvoices
            totalDebts = fetchedTotalDebts
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }

    func saveIncome() async {
        errorMessage = nil
        do {
            try await dashboardRepository.saveIncome(householdId: householdId, month: month, income: income)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
