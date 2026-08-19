import Foundation

/// Três estados possíveis do household do usuário autenticado.
///
/// `unknown` existe para nunca confundir "ainda não sei" (fetch em voo,
/// offline, token expirado, erro do PostgREST) com "confirmado: não tem
/// household" — a confusão levaria um usuário existente para o onboarding,
/// onde ele criaria um segundo household e perderia a visão dos seus dados.
enum HouseholdStatus: Equatable {
    case unknown
    case none
    case exists(householdId: UUID)
}

enum RootDestination: Equatable {
    case loading
    case login
    case onboarding
    case main
}

enum SessionRouter {
    static func destination(isAuthenticated: Bool, householdStatus: HouseholdStatus) -> RootDestination {
        guard isAuthenticated else { return .login }
        switch householdStatus {
        case .unknown: return .loading
        case .none: return .onboarding
        case .exists: return .main
        }
    }
}
