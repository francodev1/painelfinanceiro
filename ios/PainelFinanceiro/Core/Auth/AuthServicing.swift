protocol AuthServicing {
    var userChanges: AsyncStream<AuthUser?> { get }
    func currentUser() async -> AuthUser?
    func signIn(email: String, password: String) async throws
    /// Retorna `true` quando o cadastro já criou uma sessão (usuário entrou
    /// direto) e `false` quando o projeto exige confirmação por e-mail — nesse
    /// caso não há sessão e a UI precisa avisar o usuário, senão o botão
    /// "Criar conta" parece não fazer nada.
    @discardableResult
    func signUp(email: String, password: String) async throws -> Bool
    func signOut() async throws
}
