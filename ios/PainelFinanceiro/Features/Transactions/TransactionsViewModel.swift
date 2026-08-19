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
        month = DashboardAggregator.shiftMonth(month, by: -1)
        await load()
    }

    func goToNextMonth() async {
        month = DashboardAggregator.shiftMonth(month, by: 1)
        await load()
    }

    func togglePaid(_ transaction: Transaction) async {
        do {
            try await repository.setPaid(id: transaction.id, paid: !transaction.paid)
            await load()
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }

    func delete(_ transaction: Transaction) async {
        do {
            try await repository.deleteTransaction(id: transaction.id)
            await load()
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
