import Observation

@MainActor
@Observable
final class LoginViewModel {
    var email = ""
    var password = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private nonisolated(unsafe) let authService: AuthServicing

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func signIn() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            try await authService.signIn(email: email, password: password)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
