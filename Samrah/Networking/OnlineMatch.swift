import Foundation
import GameKit

// Game Center connection: carries the session messages between phones over the internet,
// so players invited by message can join from any network.
@MainActor
final class OnlineMatch: NSObject, GKMatchDelegate {
    let match: GKMatch

    // A message and the Game Center ID of the phone that sent it
    var onMessage: ((SessionMessage, String) -> Void)?
    var onConnected: ((String) -> Void)?
    var onDisconnected: ((String) -> Void)?

    init(match: GKMatch) {
        self.match = match
        super.init()
        match.delegate = self
    }

    // Sends to the chosen phones, or to everyone in the match. Messages arrive in order.
    func send(_ message: SessionMessage, to gameCenterIDs: [String]? = nil) {
        guard let data = try? JSONEncoder().encode(message) else { return }
        let targets: [GKPlayer]
        if let gameCenterIDs {
            targets = match.players.filter { gameCenterIDs.contains($0.gamePlayerID) }
        } else {
            targets = match.players
        }
        guard !targets.isEmpty else { return }
        do {
            try match.send(data, to: targets, dataMode: .reliable)
        } catch {
            print("Game Center send error: \(error)")
        }
    }

    func disconnect() {
        match.delegate = nil
        match.disconnect()
    }

    // MARK: - GKMatchDelegate (may arrive off the main thread)

    nonisolated func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        let senderID = player.gamePlayerID
        guard let message = try? JSONDecoder().decode(SessionMessage.self, from: data) else { return }
        Task { @MainActor in
            self.onMessage?(message, senderID)
        }
    }

    nonisolated func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        let playerID = player.gamePlayerID
        Task { @MainActor in
            switch state {
            case .connected:
                self.onConnected?(playerID)
            case .disconnected:
                self.onDisconnected?(playerID)
            default:
                break
            }
        }
    }
}
