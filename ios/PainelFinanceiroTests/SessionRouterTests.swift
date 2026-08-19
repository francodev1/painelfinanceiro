import XCTest
@testable import PainelFinanceiro

final class SessionRouterTests: XCTestCase {
    func test_notAuthenticated_goesToLogin() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: false, hasHousehold: false), .login)
    }

    func test_notAuthenticated_ignoresHouseholdFlag_goesToLogin() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: false, hasHousehold: true), .login)
    }

    func test_authenticatedWithoutHousehold_goesToOnboarding() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: true, hasHousehold: false), .onboarding)
    }

    func test_authenticatedWithHousehold_goesToMain() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: true, hasHousehold: true), .main)
    }
}
