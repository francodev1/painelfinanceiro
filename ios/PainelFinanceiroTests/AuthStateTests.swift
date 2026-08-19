import XCTest
@testable import PainelFinanceiro

@MainActor
final class AuthStateTests: XCTestCase {
    func test_start_setsCurrentUserFromService() async {
        let mock = AuthServiceMock()
        mock.stubbedUser = AuthUser(id: UUID(), email: "a@b.com")
        let state = AuthState(authService: mock)

        await state.start()

        XCTAssertTrue(state.isAuthenticated)
        XCTAssertEqual(state.currentUser, mock.stubbedUser)
    }

    func test_start_withNoSession_isNotAuthenticated() async {
        let mock = AuthServiceMock()
        let state = AuthState(authService: mock)

        await state.start()

        XCTAssertFalse(state.isAuthenticated)
    }

    func test_signInOnService_updatesAuthStateViaUserChanges() async throws {
        let mock = AuthServiceMock()
        let state = AuthState(authService: mock)
        await state.start()
        XCTAssertFalse(state.isAuthenticated)

        try await mock.signIn(email: "a@b.com", password: "secret")
        try await Task.sleep(nanoseconds: 100_000_000)

        XCTAssertTrue(state.isAuthenticated)
    }
}
