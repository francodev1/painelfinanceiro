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
    /// Espelha o retorno de `AuthServicing.signUp`: `false` simula um projeto
    /// com confirmação de e-mail ligada (cadastro OK, mas sem sessão).
    var signUpReturnsSession = true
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

    func signUp(email: String, password: String) async throws -> Bool {
        signUpCalls.append((email, password))
        if let signUpError { throw signUpError }
        guard signUpReturnsSession else { return false }
        let user = AuthUser(id: UUID(), email: email)
        stubbedUser = user
        continuation.yield(user)
        return true
    }

    func signOut() async throws {
        signOutCallCount += 1
        stubbedUser = nil
        continuation.yield(nil)
    }
}
