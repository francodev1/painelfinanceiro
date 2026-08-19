import XCTest
@testable import PainelFinanceiro

@MainActor
final class CreateHouseholdViewModelTests: XCTestCase {
    func test_create_success_returnsHouseholdAndClearsError() async {
        let mock = HouseholdRepositoryMock()
        let ownerID = UUID()
        let viewModel = CreateHouseholdViewModel(repository: mock, ownerID: ownerID)
        viewModel.name = "  Família Franco  "

        let household = await viewModel.create()

        XCTAssertEqual(household?.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.ownerID, ownerID)
        XCTAssertNil(viewModel.errorMessage)
    }

    func test_create_blankName_doesNotCallRepositoryAndSetsError() async {
        let mock = HouseholdRepositoryMock()
        let viewModel = CreateHouseholdViewModel(repository: mock, ownerID: UUID())
        viewModel.name = "   "

        let household = await viewModel.create()

        XCTAssertNil(household)
        XCTAssertEqual(viewModel.errorMessage, "Informe o nome da família.")
        XCTAssertTrue(mock.createCalls.isEmpty)
    }

    func test_create_failure_setsErrorMessage() async {
        let mock = HouseholdRepositoryMock()
        mock.createError = StubError(errorDescription: "network error")
        let viewModel = CreateHouseholdViewModel(repository: mock, ownerID: UUID())
        viewModel.name = "Família Franco"

        let household = await viewModel.create()

        XCTAssertNil(household)
        XCTAssertNotNil(viewModel.errorMessage)
    }
}
