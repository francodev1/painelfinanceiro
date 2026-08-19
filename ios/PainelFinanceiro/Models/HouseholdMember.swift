import Foundation

struct HouseholdMember: Codable, Equatable {
    let householdId: UUID
    let userId: UUID
    let role: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case userId = "user_id"
        case role
        case createdAt = "created_at"
    }
}
