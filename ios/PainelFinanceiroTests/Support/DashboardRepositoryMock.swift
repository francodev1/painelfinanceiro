import Foundation
@testable import PainelFinanceiro

final class DashboardRepositoryMock: DashboardRepositoring, @unchecked Sendable {
    var incomeToReturn: Double = 0
    private(set) var saveIncomeCalls: [(month: String, income: Double)] = []
    var totalCardInvoicesToReturn: Double = 0
    var totalDebtsToReturn: Double = 0

    func fetchIncome(householdId: UUID, month: String) async throws -> Double {
        incomeToReturn
    }

    func saveIncome(householdId: UUID, month: String, income: Double) async throws {
        saveIncomeCalls.append((month, income))
    }

    func fetchTotalCardInvoices(householdId: UUID) async throws -> Double {
        totalCardInvoicesToReturn
    }

    func fetchTotalDebts(householdId: UUID) async throws -> Double {
        totalDebtsToReturn
    }
}
