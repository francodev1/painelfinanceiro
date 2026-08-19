import Observation

@MainActor
@Observable
final class AuthState {
    private(set) var currentUser: AuthUser?
    private nonisolated(unsafe) let authService: AuthServicing
    private var observationTask: Task<Void, Never>?

    var isAuthenticated: Bool { currentUser != nil }

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func start() async {
        currentUser = await authService.currentUser()
        observationTask?.cancel()
        observationTask = Task { [weak self] in
            guard let self else { return }
            for await user in self.authService.userChanges {
                self.currentUser = user
            }
        }
    }

    func signOut() async throws {
        try await authService.signOut()
    }
}
