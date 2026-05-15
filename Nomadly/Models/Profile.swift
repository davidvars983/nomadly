import Foundation

struct Profile: Identifiable, Codable {
    let id: UUID
    var displayName: String
    var avatarUrl: String?
    var accountType: AccountType
    var parentId: UUID?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case avatarUrl   = "avatar_url"
        case accountType = "account_type"
        case parentId    = "parent_id"
        case createdAt   = "created_at"
    }
}

enum AccountType: String, Codable, CaseIterable {
    case child  // under 13, parent-linked, COPPA
    case teen   // 13–17, parent-linked
    case adult  // 18+
}
