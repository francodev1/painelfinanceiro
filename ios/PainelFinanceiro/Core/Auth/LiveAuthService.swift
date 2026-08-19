import Foundation
import Supabase

final class LiveAuthService: AuthServicing {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    var userChanges: AsyncStream<AuthUser?> {
        let client = self.client
        return AsyncStream { continuation in
            let task = Task {
                for await (_, session) in client.auth.authStateChanges {
                    continuation.yield(session.map { AuthUser(id: $0.user.id, email: $0.user.email) })
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func currentUser() async -> AuthUser? {
        guard let session = try? await client.auth.session else { return nil }
        return AuthUser(id: session.user.id, email: session.user.email)
    }

    func signIn(email: String, password: String) async throws {
        try await client.auth.signIn(email: email, password: password)
    }

    func signUp(email: String, password: String) async throws -> Bool {
        // AuthResponse é um enum .session(Session) / .user(User); `session` é
        // nil quando o projeto tem confirmação de e-mail ligada.
        let response = try await client.auth.signUp(email: email, password: password)
        return response.session != nil
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }
}
