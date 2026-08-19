// Sendable no protocolo (em vez de `nonisolated(unsafe)` repetido em cada
// call site) porque as implementações vivas só guardam um `let` de tipo
// Sendable e expõem apenas métodos async + um AsyncStream de valor Sendable.
protocol AuthServicing: Sendable {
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
