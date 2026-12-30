import Foundation

// The player's name and picture. Saved on this phone.
struct PlayerProfile: Codable, Equatable {
    enum Avatar: String, Codable, CaseIterable {
        case boy, girl

        var label: String { self == .boy ? "ذكر" : "أنثى" }

        // The picture's name in Assets
        var imageName: String { self == .boy ? "avatar1" : "avatar2" }
    }

    var name = ""
    var avatar = Avatar.boy

    // The name without extra spaces
    var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
}
