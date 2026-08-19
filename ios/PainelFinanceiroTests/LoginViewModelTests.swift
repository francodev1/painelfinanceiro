import XCTest
@testable import PainelFinanceiro

@MainActor
final class LoginViewModelTests: XCTestCase {
    func test_signIn_success_clearsErrorAndCallsService() async {
        let mock = AuthServiceMock()
        let viewModel = LoginViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret"

        await viewModel.signIn()

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(mock.signInCalls.first?.email, "a@b.com")
        XCTAssertEqual(mock.signInCalls.first?.password, "secret")
        XCTAssertFalse(viewModel.isLoading)
    }

    func test_signIn_failure_setsPortugueseErrorMessage() async {
        let mock = AuthServiceMock()
        mock.signInError = StubError(errorDescription: "Invalid login credentials")
        let viewModel = LoginViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "wrong"

        await viewModel.signIn()

        XCTAssertEqual(viewModel.errorMessage, "E-mail ou senha incorretos.")
        XCTAssertFalse(viewModel.isLoading)
    }
}
