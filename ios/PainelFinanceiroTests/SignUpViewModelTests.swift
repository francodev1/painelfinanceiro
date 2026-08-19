import XCTest
@testable import PainelFinanceiro

@MainActor
final class SignUpViewModelTests: XCTestCase {
    func test_signUp_success_callsServiceWithEmailAndPassword() async {
        let mock = AuthServiceMock()
        let viewModel = SignUpViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret123"
        viewModel.confirmPassword = "secret123"

        await viewModel.signUp()

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(mock.signUpCalls.first?.email, "a@b.com")
        XCTAssertEqual(mock.signUpCalls.first?.password, "secret123")
    }

    func test_signUp_mismatchedPasswords_doesNotCallServiceAndSetsError() async {
        let mock = AuthServiceMock()
        let viewModel = SignUpViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret123"
        viewModel.confirmPassword = "different"

        await viewModel.signUp()

        XCTAssertEqual(viewModel.errorMessage, "As senhas não coincidem.")
        XCTAssertTrue(mock.signUpCalls.isEmpty)
    }

    func test_signUp_failure_setsPortugueseErrorMessage() async {
        let mock = AuthServiceMock()
        mock.signUpError = StubError(errorDescription: "User already registered")
        let viewModel = SignUpViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret123"
        viewModel.confirmPassword = "secret123"

        await viewModel.signUp()

        XCTAssertEqual(viewModel.errorMessage, "Este e-mail já está cadastrado.")
    }
}
