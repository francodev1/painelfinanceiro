import SwiftUI

struct RootView: View {
    let authService: AuthServicing
    let householdRepository: HouseholdRepositoring
    @Environment(AuthState.self) private var authState
    @State private var householdStatus: HouseholdStatus = .unknown
    @State private var showSignUp = false

    var body: some View {
        let destination = SessionRouter.destination(
            isAuthenticated: authState.isAuthenticated,
            householdStatus: householdStatus
        )

        Group {
            switch destination {
            case .loading:
                ProgressView()
            case .login:
                NavigationStack {
                    VStack {
                        LoginView(authService: authService)
                        Button("Criar conta") { showSignUp = true }
                    }
                    .navigationDestination(isPresented: $showSignUp) {
                        SignUpView(authService: authService)
                    }
                }
            case .onboarding:
                NavigationStack {
                    CreateHouseholdView(
                        repository: householdRepository,
                        ownerID: authState.currentUser?.id ?? UUID(),
                        onSuccess: { household in householdStatus = .exists(householdId: household.id) }
                    )
                }
            case .main:
                if case .exists(let householdId) = householdStatus, let userId = authState.currentUser?.id {
                    MainTabView(authState: authState, householdId: householdId, userId: userId)
                } else {
                    ProgressView()
                }
            }
        }
        .task(id: authState.currentUser) {
            await refreshHousehold()
        }
    }

    private func refreshHousehold() async {
        guard let userID = authState.currentUser?.id else {
            // Sem sessão o SessionRouter roteia para .login de qualquer forma,
            // mas o estado fica honesto (nada foi confirmado sobre household).
            householdStatus = .unknown
            return
        }
        // Descarta o status do usuário anterior antes de consultar o novo.
        householdStatus = .unknown
        do {
            let membership = try await householdRepository.fetchMembership(userID: userID)
            if let membership {
                householdStatus = .exists(householdId: membership.householdId)
            } else {
                householdStatus = .none
            }
        } catch {
            // Erro (offline, token expirado, 5xx) nunca vira "não tem household":
            // isso mandaria um usuário existente para o onboarding criar um
            // household duplicado. Fica em .unknown e mostra loading.
            householdStatus = .unknown
        }
    }
}
