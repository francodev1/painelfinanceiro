import Foundation
import Supabase

// Sendable pelo mesmo motivo de AuthServicing: evita `nonisolated(unsafe)`
// espalhado por cada ViewModel/View que injeta o repositório.
protocol HouseholdRepositoring: Sendable {
    func fetchMembership(userID: UUID) async throws -> HouseholdMember?
    func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household
}

private struct HouseholdInsert: Encodable {
    let id: UUID
    let name: String
}

private struct HouseholdMemberInsert: Encodable {
    let householdId: UUID
    let userId: UUID
    let role: String

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case userId = "user_id"
        case role
    }
}

final class LiveHouseholdRepository: HouseholdRepositoring {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    func fetchMembership(userID: UUID) async throws -> HouseholdMember? {
        let members: [HouseholdMember] = try await client
            .from("household_members")
            .select()
            .eq("user_id", value: userID)
            .limit(1)
            .execute()
            .value
        return members.first
    }

    // Espelha create-household-form.tsx: UUID gerado no cliente, sem
    // `.select()` no insert de households (RETURNING é bloqueado pela
    // policy de SELECT antes de existir a linha em household_members).
    func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household {
        let householdID = UUID()
        try await client
            .from("households")
            .insert(HouseholdInsert(id: householdID, name: name))
            .execute()
        try await client
            .from("household_members")
            .insert(HouseholdMemberInsert(householdId: householdID, userId: ownerID, role: "owner"))
            .execute()
        return Household(id: householdID, name: name, createdAt: Date())
    }
}
