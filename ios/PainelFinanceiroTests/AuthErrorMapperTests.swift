import XCTest
@testable import PainelFinanceiro

final class AuthErrorMapperTests: XCTestCase {
    func test_invalidCredentials_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "Invalid login credentials"))
        XCTAssertEqual(message, "E-mail ou senha incorretos.")
    }

    func test_userAlreadyRegistered_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "User already registered"))
        XCTAssertEqual(message, "Este e-mail já está cadastrado.")
    }

    func test_networkError_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "The network connection was lost"))
        XCTAssertEqual(message, "Sem conexão com a internet. Tente novamente.")
    }

    func test_unknownError_fallsBackToOriginalDescription() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "Something odd happened"))
        XCTAssertEqual(message, "Something odd happened")
    }
}
