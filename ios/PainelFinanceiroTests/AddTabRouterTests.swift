import XCTest
@testable import PainelFinanceiro

final class AddTabRouterTests: XCTestCase {
    func test_tappingAdd_keepsCurrentSelectionAndShowsSheet() {
        for current in TabSelection.allCases where current != .add {
            let result = AddTabRouter.handle(current: current, tapped: .add)
            XCTAssertEqual(result.selection, current)
            XCTAssertTrue(result.showAddSheet)
        }
    }

    func test_tappingNonAddTab_changesSelectionAndHidesSheet() {
        let result = AddTabRouter.handle(current: .dashboard, tapped: .transactions)
        XCTAssertEqual(result.selection, .transactions)
        XCTAssertFalse(result.showAddSheet)
    }

    func test_tappingSameNonAddTab_keepsSelectionAndHidesSheet() {
        let result = AddTabRouter.handle(current: .profile, tapped: .profile)
        XCTAssertEqual(result.selection, .profile)
        XCTAssertFalse(result.showAddSheet)
    }
}
