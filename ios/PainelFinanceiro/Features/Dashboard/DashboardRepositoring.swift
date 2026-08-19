import Foundation
import Supabase

protocol DashboardRepositoring: Sendable {
    func fetchIncome(householdId: UUID, month: String) async throws -> Double
    func saveIncome(householdId: UUID, month: String, income: Double) async throws
    func fetchTotalCardInvoices(householdId: UUID) async throws -> Double
    func fetchTotalDebts(householdId: UUID) async throws -> Double
}

private struct IncomeRow: Decodable {
    let income: Double
}

private struct InvoiceRow: Decodable {
    let invoice: Double
}

private struct DebtRow: Decodable {
    let currentValue: Double

    enum CodingKeys: String, CodingKey {
        case currentValue = "current_value"
    }
}

private struct IncomeUpsert: Encodable {
    let householdId: UUID
    let month: String
    let income: Double

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case month, income
    }
}

final class LiveDashboardRepository: DashboardRepositoring {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    func fetchIncome(householdId: UUID, month: String) async throws -> Double {
        let rows: [IncomeRow] = try await client
            .from("monthly_income")
            .select("income")
            .eq("household_id", value: householdId)
            .eq("month", value: month)
            .execute()
            .value
        return rows.first?.income ?? 0
    }

    func saveIncome(householdId: UUID, month: String, income: Double) async throws {
        try await client
            .from("monthly_income")
            .upsert(IncomeUpsert(householdId: householdId, month: month, income: income), onConflict: "household_id,month")
            .execute()
    }

    func fetchTotalCardInvoices(householdId: UUID) async throws -> Double {
        let rows: [InvoiceRow] = try await client
            .from("cards")
            .select("invoice")
            .eq("household_id", value: householdId)
            .execute()
            .value
        return rows.reduce(0) { $0 + $1.invoice }
    }

    func fetchTotalDebts(householdId: UUID) async throws -> Double {
        let rows: [DebtRow] = try await client
            .from("debts")
            .select("current_value")
            .eq("household_id", value: householdId)
            .execute()
            .value
        return rows.reduce(0) { $0 + $1.currentValue }
    }
}
