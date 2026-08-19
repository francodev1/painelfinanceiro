import SwiftUI

struct RootView: View {
    let authService: AuthServicing
    nonisolated(unsafe) let householdRepository: HouseholdRepositoring
    @Environment(AuthState.self) private var authState
    @State private var hasHousehold = false
    @State private var showSignUp = false

    var body: some View {
        let destination = SessionRouter.destination(
            isAuthenticated: authState.isAuthenticated,
            hasHousehold: hasHousehold
        )

        Group {
            switch destination {
            case .login:
                NavigationStack {
                    VStack {
                        LoginView(authService: authService)
                        Button(showSignUp ? "" : "Criar conta") { showSignUp = true }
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
                        onSuccess: { _ in hasHousehold = true }
                    )
                }
            case .main:
                MainPlaceholderView(authState: authState)
            }
        }
        .task(id: authState.currentUser) {
            await refreshHousehold()
        }
    }

    private func refreshHousehold() async {
        guard let userID = authState.currentUser?.id else {
            hasHousehold = false
            return
        }
        hasHousehold = (try? await householdRepository.fetchMembership(userID: userID)) != nil
    }
}
