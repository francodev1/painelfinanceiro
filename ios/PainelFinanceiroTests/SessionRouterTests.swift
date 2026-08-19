import XCTest
@testable import PainelFinanceiro

final class SessionRouterTests: XCTestCase {
    func test_notAuthenticated_unknownHousehold_goesToLogin() {
        XCTAssertEqual(
            SessionRouter.destination(isAuthenticated: false, householdStatus: .unknown),
            .login
        )
    }

    func test_notAuthenticated_noHousehold_goesToLogin() {
        XCTAssertEqual(
            SessionRouter.destination(isAuthenticated: false, householdStatus: .none),
            .login
        )
    }

    func test_notAuthenticated_existingHousehold_stillGoesToLogin() {
        XCTAssertEqual(
            SessionRouter.destination(isAuthenticated: false, householdStatus: .exists(householdId: UUID())),
            .login
        )
    }

    func test_authenticated_unknownHousehold_goesToLoading() {
        XCTAssertEqual(
            SessionRouter.destination(isAuthenticated: true, householdStatus: .unknown),
            .loading
        )
    }

    func test_authenticated_noHousehold_goesToOnboarding() {
        XCTAssertEqual(
            SessionRouter.destination(isAuthenticated: true, householdStatus: .none),
            .onboarding
        )
    }

    func test_authenticated_existingHousehold_goesToMain() {
        XCTAssertEqual(
            SessionRouter.destination(isAuthenticated: true, householdStatus: .exists(householdId: UUID())),
            .main
        )
    }
}
