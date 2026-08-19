enum RootDestination: Equatable {
    case login
    case onboarding
    case main
}

enum SessionRouter {
    static func destination(isAuthenticated: Bool, hasHousehold: Bool) -> RootDestination {
        guard isAuthenticated else { return .login }
        return hasHousehold ? .main : .onboarding
    }
}
