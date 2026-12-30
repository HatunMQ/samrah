import Foundation

// What a player card shows on screen. Not the full player data used by the game.
struct PlayerCardItem: Identifiable {
    var id = UUID()
    let name: String
    let avatar: String
    var subtitle: String? = nil
}
