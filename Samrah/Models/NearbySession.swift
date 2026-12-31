import Foundation

// A session around this phone that a player can join without typing its code
nonisolated struct NearbySession: Identifiable, Equatable, Sendable {
    let code: String
    let hostName: String
    let hostAvatar: String

    var id: String { code }
}
