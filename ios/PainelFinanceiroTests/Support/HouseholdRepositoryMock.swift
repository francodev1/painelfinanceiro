import Foundation
@testable import PainelFinanceiro

final class HouseholdRepositoryMock: HouseholdRepositoring {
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
