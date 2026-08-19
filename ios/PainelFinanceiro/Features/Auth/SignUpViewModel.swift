import Observation

@MainActor
@Observable
final class SignUpViewModel {
    var email = ""
    var password = ""
    var confirmPassword = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// `true` quando o cadastro foi aceito mas ainda não gerou sessão — o
    /// projeto exige confirmação por e-mail.
    private(set) var confirmationPending = false
    /// Mensagem neutra (não é erro) exibida quando `confirmationPending`.
    private(set) var infoMessage: String?

    private nonisolated(unsafe) let authService: AuthServicing

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func signUp() async {
        errorMessage = nil
        infoMessage = nil
        confirmationPending = false
        guard password == confirmPassword else {
            errorMessage = "As senhas não coincidem."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let hasSession = try await authService.signUp(email: email, password: password)
            // Com sessão, o AuthState pega a mudança via `userChanges` e o
            // RootView navega sozinho — nada a mostrar aqui.
            if !hasSession {
                confirmationPending = true
                infoMessage = "Enviamos um e-mail de confirmação. Verifique sua caixa de entrada para ativar sua conta."
            }
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
