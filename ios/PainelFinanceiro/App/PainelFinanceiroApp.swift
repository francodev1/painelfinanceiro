import SwiftUI

@main
struct PainelFinanceiroApp: App {
    private let authService: AuthServicing = LiveAuthService()
    private let householdRepository: HouseholdRepositoring = LiveHouseholdRepository()
    @State private var authState: AuthState

    init() {
        _authState = State(initialValue: AuthState(authService: LiveAuthService()))
    }

    var body: some Scene {
        WindowGroup {
            RootView(authService: authService, householdRepository: householdRepository)
                .environment(authState)
                .task { await authState.start() }
        }
    }
}
