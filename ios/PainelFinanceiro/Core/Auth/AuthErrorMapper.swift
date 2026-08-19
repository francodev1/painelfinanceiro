import Foundation

enum AuthErrorMapper {
    /// Códigos de `URLError` que significam "sem conexão utilizável".
    /// Checar o código é mais confiável que casar substring: o erro offline
    /// mais comum (`.notConnectedToInternet`) é localizado como "The Internet
    /// connection appears to be offline" — sem a palavra "network".
    private static let connectivityErrorCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .timedOut,
        .cannotConnectToHost,
        .dataNotAllowed
    ]

    private static let networkMessage = "Sem conexão com a internet. Tente novamente."

    static func message(for error: Error) -> String {
        if let urlError = error as? URLError, connectivityErrorCodes.contains(urlError.code) {
            return networkMessage
        }

        let description = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription

        if description == "Invalid login credentials" {
            return "E-mail ou senha incorretos."
        }
        if description.contains("already registered") {
            return "Este e-mail já está cadastrado."
        }
        if description == "Password should be at least 6 characters" {
            return "A senha precisa ter pelo menos 6 caracteres."
        }
        // Fallback para erros que não são URLError mas descrevem falha de rede.
        if description.lowercased().contains("network") {
            return networkMessage
        }
        return description
    }
}
