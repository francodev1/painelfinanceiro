import XCTest
@testable import PainelFinanceiro

@MainActor
final class TransactionFormViewModelTests: XCTestCase {
    func test_save_createMode_success_callsCreateTransaction() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), defaultDate: "2026-08-01")
        viewModel.descriptionText = "Mercado"
        viewModel.valueText = "150"

        let success = await viewModel.save()

        XCTAssertTrue(success)
        XCTAssertEqual(mock.createCalls.first?.description, "Mercado")
        XCTAssertEqual(mock.createCalls.first?.value, 150)
        XCTAssertTrue(mock.updateCalls.isEmpty)
    }

    func test_save_editMode_success_callsUpdateTransaction() async {
        let mock = TransactionRepositoryMock()
        let householdId = UUID()
        let existing = Transaction(id: UUID(), householdId: householdId, date: "2026-08-01", description: "Antigo", category: "Outros", paymentMethod: "Pix", type: .variable, value: 10, paid: false, createdBy: nil, createdAt: "")
        let viewModel = TransactionFormViewModel(repository: mock, householdId: householdId, userId: UUID(), editing: existing, defaultDate: "2026-08-01")
        viewModel.descriptionText = "Atualizado"
        viewModel.valueText = "200"

        let success = await viewModel.save()

        XCTAssertTrue(success)
        XCTAssertEqual(mock.updateCalls.first?.id, existing.id)
        XCTAssertEqual(mock.updateCalls.first?.householdId, householdId)
        XCTAssertEqual(mock.updateCalls.first?.description, "Atualizado")
        XCTAssertTrue(mock.createCalls.isEmpty)
    }

    func test_save_blankDescription_doesNotCallRepositoryAndSetsError() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), defaultDate: "2026-08-01")
        viewModel.descriptionText = ""
        viewModel.valueText = "100"

        let success = await viewModel.save()

        XCTAssertFalse(success)
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertTrue(mock.createCalls.isEmpty)
    }

    func test_save_invalidValue_doesNotCallRepositoryAndSetsError() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), defaultDate: "2026-08-01")
        viewModel.descriptionText = "Mercado"
        viewModel.valueText = "abc"

        let success = await viewModel.save()

        XCTAssertFalse(success)
        XCTAssertTrue(mock.createCalls.isEmpty)
    }
}
