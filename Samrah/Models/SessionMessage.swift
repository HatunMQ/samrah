import Foundation

// A player as sent between phones
nonisolated struct SessionPlayer: Codable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let avatar: String
    let isHost: Bool
}

// Everything the phones can say to each other
nonisolated enum SessionMessage: Codable, Sendable {
    case join(SessionPlayer)         // Player to host: let me in
    case players([SessionPlayer])    // Host to everyone: the current list
    case startGame(narratorID: UUID) // Host to everyone: the game starts, Fahd speaks from this phone
    case game(GameMessage)           // Anything that happens inside the game
}
