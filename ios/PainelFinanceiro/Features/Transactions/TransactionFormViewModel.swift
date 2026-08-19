import Foundation
import Observation

@MainActor
@Observable
final class TransactionFormViewModel {
    var date: String
    var descriptionText: String
    var category: String
    var paymentMethod: String
    var type: TransactionType
    var valueText: String
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let repository: TransactionRepositoring
    private let householdId: UUID
    private let userId: UUID
    private let editingId: UUID?

    init(repository: TransactionRepositoring, householdId: UUID, userId: UUID, editing transaction: Transaction? = nil, defaultDate: String) {
        self.repository = repository
        self.householdId = householdId
        self.userId = userId
        self.editingId = transaction?.id
        self.date = transaction?.date ?? defaultDate
        self.descriptionText = transaction?.description ?? ""
        self.category = transaction?.category ?? TransactionConstants.categories[0]
        self.paymentMethod = transaction?.paymentMethod ?? TransactionConstants.paymentMethods[0]
        self.type = transaction?.type ?? .variable
        self.valueText = transaction.map { String($0.value) } ?? ""
    }

    var isEditing: Bool {
        editingId != nil
    }

    func save() async -> Bool {
        guard !descriptionText.isEmpty else {
            errorMessage = "Preencha a descrição."
            return false
        }
        guard let value = Double(valueText.replacingOccurrences(of: ",", with: ".")), value > 0 else {
            errorMessage = "Informe um valor válido."
            return false
        }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            if let editingId {
                try await repository.updateTransaction(
                    id: editingId, householdId: householdId, date: date, description: descriptionText, category: category,
                    paymentMethod: paymentMethod, type: type, value: value
                )
            } else {
                _ = try await repository.createTransaction(
                    householdId: householdId, createdBy: userId, date: date, description: descriptionText,
                    category: category, paymentMethod: paymentMethod, type: type, value: value
                )
            }
            return true
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
            return false
        }
    }
}
