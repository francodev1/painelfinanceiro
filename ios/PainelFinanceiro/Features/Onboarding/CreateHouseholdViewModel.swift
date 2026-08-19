import Foundation
import Observation

@MainActor
@Observable
final class CreateHouseholdViewModel {
    var name = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private nonisolated(unsafe) let repository: HouseholdRepositoring
    private let ownerID: UUID

    init(repository: HouseholdRepositoring, ownerID: UUID) {
        self.repository = repository
        self.ownerID = ownerID
    }

    func create() async -> Household? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "Informe o nome da família."
            return nil
        }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            return try await repository.createOwnHousehold(name: trimmedName, ownerID: ownerID)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
            return nil
        }
    }
}
