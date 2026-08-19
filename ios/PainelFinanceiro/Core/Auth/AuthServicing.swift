protocol AuthServicing {
    var userChanges: AsyncStream<AuthUser?> { get }
    func currentUser() async -> AuthUser?
    func signIn(email: String, password: String) async throws
    func signUp(email: String, password: String) async throws
    func signOut() async throws
}
