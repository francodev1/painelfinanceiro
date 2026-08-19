import Foundation
@testable import PainelFinanceiro

// @unchecked Sendable: this mock is only ever created and used from @MainActor
// test methods (never truly shared across concurrent isolation domains). The
// annotation is required so Swift 6 strict concurrency allows AuthStateTests
// to call async AuthServicing methods directly on the concrete mock type.
final class AuthServiceMock: AuthServicing, @unchecked Sendable {
    private(set) var signInCalls: [(email: String, password: String)] = []
    private(set) var signUpCalls: [(email: String, password: String)] = []
    private(set) var signOutCallCount = 0
    var signInError: Error?
    var signUpError: Error?
    var stubbedUser: AuthUser?

    private let stream: AsyncStream<AuthUser?>
    private let continuation: AsyncStream<AuthUser?>.Continuation

    init() {
        (stream, continuation) = AsyncStream<AuthUser?>.makeStream()
    }

    var userChanges: AsyncStream<AuthUser?> { stream }

    func currentUser() async -> AuthUser? { stubbedUser }

    func signIn(email: String, password: String) async throws {
        signInCalls.append((email, password))
        if let signInError { throw signInError }
        let user = AuthUser(id: UUID(), email: email)
        stubbedUser = user
        continuation.yield(user)
    }

    func signUp(email: String, password: String) async throws {
        signUpCalls.append((email, password))
        if let signUpError { throw signUpError }
        let user = AuthUser(id: UUID(), email: email)
        stubbedUser = user
        continuation.yield(user)
    }

    func signOut() async throws {
        signOutCallCount += 1
        stubbedUser = nil
        continuation.yield(nil)
    }
}
