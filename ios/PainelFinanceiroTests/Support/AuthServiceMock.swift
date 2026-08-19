import Foundation
@testable import PainelFinanceiro

final class AuthServiceMock: AuthServicing {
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
