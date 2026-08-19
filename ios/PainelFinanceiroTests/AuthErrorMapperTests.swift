import Foundation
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

    func test_notConnectedToInternetURLError_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: URLError(.notConnectedToInternet))
        XCTAssertEqual(message, "Sem conexão com a internet. Tente novamente.")
    }

    func test_timedOutURLError_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: URLError(.timedOut))
        XCTAssertEqual(message, "Sem conexão com a internet. Tente novamente.")
    }

    func test_nonConnectivityURLError_doesNotMapToNetworkMessage() {
        let message = AuthErrorMapper.message(for: URLError(.badServerResponse))
        XCTAssertNotEqual(message, "Sem conexão com a internet. Tente novamente.")
        XCTAssertFalse(message.isEmpty)
    }

    func test_shortPassword_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(
            for: StubError(errorDescription: "Password should be at least 6 characters")
        )
        XCTAssertEqual(message, "A senha precisa ter pelo menos 6 caracteres.")
    }

    func test_unknownError_fallsBackToOriginalDescription() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "Something odd happened"))
        XCTAssertEqual(message, "Something odd happened")
    }
}
