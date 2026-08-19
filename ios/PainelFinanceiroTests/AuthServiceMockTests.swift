import XCTest
@testable import PainelFinanceiro

final class AuthServiceMockTests: XCTestCase {
    func test_signIn_success_recordsCallAndYieldsUser() async throws {
        let mock = AuthServiceMock()
        var iterator = mock.userChanges.makeAsyncIterator()

        try await mock.signIn(email: "a@b.com", password: "secret")

        XCTAssertEqual(mock.signInCalls.first?.email, "a@b.com")
        let next = await iterator.next()
        let yielded = try XCTUnwrap(next)
        XCTAssertEqual(yielded?.email, "a@b.com")
    }

    func test_signIn_failure_throwsConfiguredErrorAndDoesNotStubUser() async {
        let mock = AuthServiceMock()
        mock.signInError = StubError(errorDescription: "Invalid login credentials")

        do {
            try await mock.signIn(email: "a@b.com", password: "wrong")
            XCTFail("Deveria lançar erro")
        } catch {
            XCTAssertNil(mock.stubbedUser)
        }
    }

    func test_signOut_clearsUserAndYieldsNil() async throws {
        let mock = AuthServiceMock()
        mock.stubbedUser = AuthUser(id: UUID(), email: "a@b.com")
        var iterator = mock.userChanges.makeAsyncIterator()

        try await mock.signOut()

        XCTAssertEqual(mock.signOutCallCount, 1)
        let next = await iterator.next()
        let yielded = try XCTUnwrap(next)
        XCTAssertNil(yielded)
    }
}
