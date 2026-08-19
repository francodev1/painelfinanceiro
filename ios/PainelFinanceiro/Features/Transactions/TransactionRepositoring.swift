import Foundation
import Supabase

protocol TransactionRepositoring: Sendable {
    func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction]
    func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction
    func updateTransaction(id: UUID, householdId: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws
    func setPaid(id: UUID, householdId: UUID, paid: Bool) async throws
    func deleteTransaction(id: UUID, householdId: UUID) async throws
}

private struct TransactionInsert: Encodable {
    let householdId: UUID
    let createdBy: UUID
    let date: String
    let description: String
    let category: String
    let paymentMethod: String
    let type: TransactionType
    let value: Double
    let paid: Bool

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case createdBy = "created_by"
        case date, description, category
        case paymentMethod = "payment_method"
        case type, value, paid
    }
}

private struct TransactionUpdate: Encodable {
    let date: String
    let description: String
    let category: String
    let paymentMethod: String
    let type: TransactionType
    let value: Double

    enum CodingKeys: String, CodingKey {
        case date, description, category
        case paymentMethod = "payment_method"
        case type, value
    }
}

final class LiveTransactionRepository: TransactionRepositoring {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction] {
        try await client
            .from("transactions")
            .select()
            .eq("household_id", value: householdId)
            .gte("date", value: from)
            .lt("date", value: to)
            .order("date", ascending: false)
            .execute()
            .value
    }

    func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction {
        let insert = TransactionInsert(
            householdId: householdId, createdBy: createdBy, date: date, description: description,
            category: category, paymentMethod: paymentMethod, type: type, value: value, paid: false
        )
        return try await client
            .from("transactions")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value
    }

    func updateTransaction(id: UUID, householdId: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws {
        let update = TransactionUpdate(date: date, description: description, category: category, paymentMethod: paymentMethod, type: type, value: value)
        try await client.from("transactions").update(update)
            .eq("id", value: id)
            .eq("household_id", value: householdId)
            .execute()
    }

    func setPaid(id: UUID, householdId: UUID, paid: Bool) async throws {
        try await client.from("transactions").update(["paid": paid])
            .eq("id", value: id)
            .eq("household_id", value: householdId)
            .execute()
    }

    func deleteTransaction(id: UUID, householdId: UUID) async throws {
        try await client.from("transactions").delete()
            .eq("id", value: id)
            .eq("household_id", value: householdId)
            .execute()
    }
}
