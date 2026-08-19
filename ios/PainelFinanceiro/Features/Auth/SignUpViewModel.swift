import Observation

@MainActor
@Observable
final class SignUpViewModel {
    var email = ""
    var password = ""
    var confirmPassword = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private nonisolated(unsafe) let authService: AuthServicing

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func signUp() async {
        errorMessage = nil
        guard password == confirmPassword else {
            errorMessage = "As senhas não coincidem."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            try await authService.signUp(email: email, password: password)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
