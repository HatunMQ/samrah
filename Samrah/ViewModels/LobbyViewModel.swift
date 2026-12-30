import Foundation
import GameKit
import Observation

@MainActor
@Observable
final class LobbyViewModel {
    let isHost: Bool
    let minimumPlayers = RoleRules.minPlayers
    private let network: SessionNetwork

    init(network: SessionNetwork, isHost: Bool) {
        self.network = network
        self.isHost = isHost
    }

    var code: String { network.code }
    var hasStarted: Bool { network.hasStarted }
    var hasEnded: Bool { network.hasEnded }

    var players: [PlayerCardItem] {
        network.players.map { player in
            PlayerCardItem(id: player.id,
                           name: player.name,
                           avatar: player.avatar,
                           subtitle: subtitle(for: player))
        }
    }

    var canStart: Bool {
        isHost && players.count >= minimumPlayers
    }

    var title: String {
        if !isHost { return "حيّاك في الجلسة" }
        return canStart ? "اكتملت اللمّة!" : "جلستك جاهزة"
    }

    // No message once the host can start
    var message: String? {
        if !isHost { return "ننتظر البداية من \(hostName)" }
        return canStart ? nil : "ننتظر الباقين يدخلون..."
    }

    var shareText: String {
        "ادخل جلستنا في سمرة، الكود: \(code)"
    }

    // The host opens a new session. A joined player is already connected.
    func openSession() {
        if isHost && code.isEmpty {
            network.createSession()
        }
    }

    // Everyone except the host, to choose another phone for Fahd's voice
    var otherPlayers: [PlayerCardItem] {
        players.filter { $0.id != network.myID }
    }

    // Fahd's voice comes from the host's phone, unless the host chose another player
    func startGame(narratorID: UUID? = nil) {
        guard canStart else { return }
        network.startGame(narratorID: narratorID ?? network.myID)
    }

    func leave() {
        network.leave()
    }

    /// Opens Apple's invite screen. Friends who accept join from any network.
    /// Returns false if the host has to sign in to Game Center first.
    func inviteOnline() -> Bool {
        let network = network
        let result = GameCenterService.shared.invitePlayers(addingTo: network.onlineMatch) { match in
            network.addOnlineMatch(match)
        }
        return result == .opened
    }

    private var hostName: String {
        network.players.first { $0.isHost }?.name ?? "المضيف"
    }

    private func subtitle(for player: SessionPlayer) -> String? {
        if player.isHost { return "المضيف" }
        return player.id == network.myID ? "أنت" : nil
    }
}
