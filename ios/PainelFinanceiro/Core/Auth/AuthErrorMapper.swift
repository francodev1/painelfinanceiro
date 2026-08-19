import Foundation

enum AuthErrorMapper {
    static func message(for error: Error) -> String {
        let description = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription

        if description == "Invalid login credentials" {
            return "E-mail ou senha incorretos."
        }
        if description.contains("already registered") {
            return "Este e-mail já está cadastrado."
        }
        if description.lowercased().contains("network") {
            return "Sem conexão com a internet. Tente novamente."
        }
        return description
    }
}
