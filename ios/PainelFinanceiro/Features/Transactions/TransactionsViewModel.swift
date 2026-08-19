import Foundation
import Observation

@MainActor
@Observable
final class TransactionsViewModel {
    private(set) var month: String
    private(set) var transactions: [Transaction] = []
    var searchText: String = ""
    var categoryFilter: String?
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let householdId: UUID
    private let repository: TransactionRepositoring

    init(householdId: UUID, month: String, repository: TransactionRepositoring) {
        self.householdId = householdId
        self.month = month
        self.repository = repository
    }

    var filteredTransactions: [Transaction] {
        transactions.filter { transaction in
            let matchesSearch = searchText.isEmpty || transaction.description.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = categoryFilter == nil || transaction.category == categoryFilter
            return matchesSearch && matchesCategory
        }
    }

    func load() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let nextMonth = DashboardAggregator.shiftMonth(month, by: 1)
            transactions = try await repository.fetchTransactions(householdId: householdId, from: "\(month)-01", to: "\(nextMonth)-01")
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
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

    func togglePaid(_ transaction: Transaction) async {
        do {
            try await repository.setPaid(id: transaction.id, householdId: householdId, paid: !transaction.paid)
            await load()
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }

    func delete(_ transaction: Transaction) async {
        do {
            try await repository.deleteTransaction(id: transaction.id, householdId: householdId)
            await load()
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
