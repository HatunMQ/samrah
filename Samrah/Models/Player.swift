import Foundation

struct Player: Codable {
    enum Avatar: String, Codable, CaseIterable {
        case boy, girl
        var label: String { self == .boy ? "ذكر" : "أنثى" }
    }
    var name = ""
    var avatar = Avatar.boy
    var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
}
