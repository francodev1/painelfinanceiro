import Foundation
@testable import PainelFinanceiro

// @unchecked Sendable: HouseholdRepositoring exige Sendable, mas este mock
// guarda estado mutável de gravação de chamadas. É usado só de dentro de
// testes @MainActor, nunca compartilhado entre domínios de isolamento.
final class HouseholdRepositoryMock: HouseholdRepositoring, @unchecked Sendable {
    private(set) var createCalls: [(name: String, ownerID: UUID)] = []
    var createError: Error?
    var membershipToReturn: HouseholdMember?

    func fetchMembership(userID: UUID) async throws -> HouseholdMember? {
        membershipToReturn
    }

    func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household {
        createCalls.append((name, ownerID))
        if let createError { throw createError }
        return Household(id: UUID(), name: name, createdAt: Date())
    }
}
