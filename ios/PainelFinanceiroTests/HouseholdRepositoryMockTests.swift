import XCTest
@testable import PainelFinanceiro

final class HouseholdRepositoryMockTests: XCTestCase {
    func test_createOwnHousehold_recordsCallAndReturnsHousehold() async throws {
        let mock = HouseholdRepositoryMock()
        let ownerID = UUID()

        let household = try await mock.createOwnHousehold(name: "Família Franco", ownerID: ownerID)

        XCTAssertEqual(household.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.ownerID, ownerID)
    }

    func test_fetchMembership_returnsConfiguredValue() async throws {
        let mock = HouseholdRepositoryMock()
        let member = HouseholdMember(householdId: UUID(), userId: UUID(), role: "owner", createdAt: Date())
        mock.membershipToReturn = member

        let result = try await mock.fetchMembership(userID: member.userId)

        XCTAssertEqual(result, member)
    }
}
