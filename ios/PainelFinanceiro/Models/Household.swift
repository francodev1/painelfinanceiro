import Foundation

struct Household: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name
        case createdAt = "created_at"
    }
}
