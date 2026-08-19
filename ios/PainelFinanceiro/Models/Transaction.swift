import Foundation

enum TransactionType: String, Codable, CaseIterable {
    case fixed = "Fixo"
    case variable = "Variável"
}

struct Transaction: Codable, Equatable, Identifiable {
    let id: UUID
    let householdId: UUID
    var date: String
    var description: String
    var category: String
    var paymentMethod: String
    var type: TransactionType
    var value: Double
    var paid: Bool
    let createdBy: UUID?
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case date, description, category
        case paymentMethod = "payment_method"
        case type, value, paid
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

enum TransactionConstants {
    static let categories = [
        "Moradia", "Alimentação", "Transporte", "Saúde", "Educação", "Lazer",
        "Cartão de Crédito", "Dívidas/Empréstimos", "Assinaturas", "Cuidado Pessoal", "Filhos/Pets", "Outros",
    ]
    static let paymentMethods = ["Dinheiro", "Pix", "Débito", "Crédito", "Boleto", "Transferência"]
}
