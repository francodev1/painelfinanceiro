import Foundation
@testable import PainelFinanceiro

final class TransactionRepositoryMock: TransactionRepositoring, @unchecked Sendable {
    private(set) var fetchCalls: [(from: String, to: String)] = []
    var transactionsToReturn: [Transaction] = []
    var fetchError: Error?
    var createError: Error?
    private(set) var createCalls: [(date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double)] = []
    var stubbedCreatedTransaction: Transaction?
    private(set) var updateCalls: [(id: UUID, householdId: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double)] = []
    private(set) var setPaidCalls: [(id: UUID, householdId: UUID, paid: Bool)] = []
    private(set) var deleteCalls: [(id: UUID, householdId: UUID)] = []

    func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction] {
        fetchCalls.append((from, to))
        if let fetchError { throw fetchError }
        return transactionsToReturn
    }

    func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction {
        createCalls.append((date, description, category, paymentMethod, type, value))
        if let createError { throw createError }
        return stubbedCreatedTransaction ?? Transaction(
            id: UUID(), householdId: householdId, date: date, description: description,
            category: category, paymentMethod: paymentMethod, type: type, value: value,
            paid: false, createdBy: createdBy, createdAt: ""
        )
    }

    func updateTransaction(id: UUID, householdId: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws {
        updateCalls.append((id, householdId, date, description, category, paymentMethod, type, value))
    }

    func setPaid(id: UUID, householdId: UUID, paid: Bool) async throws {
        setPaidCalls.append((id, householdId, paid))
    }

    func deleteTransaction(id: UUID, householdId: UUID) async throws {
        deleteCalls.append((id, householdId))
    }
}
