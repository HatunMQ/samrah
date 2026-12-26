import Foundation

// Connects Hajer's game screens to the session network
@MainActor
final class NetworkGameSession: GameSessionService {
    let gangChooseDuration = 30
    private(set) var myAssignment: RoleAssignment

    var onNightStarted: (() -> Void)?
    var onGangChoicesChanged: ((GangChoicesUpdate) -> Void)?
    var onGangResult: ((GangResult) -> Void)?

    private let network: SessionNetwork
    // Exists on the host's phone only
    private var engine: GameHostEngine?

    init(network: SessionNetwork) {
        self.network = network
        // Replaced as soon as the host sends the real role
        myAssignment = RoleAssignment(playerID: network.myID.uuidString,
                                      role: .citizen,
                                      gangPartners: [])

        network.onHostStart = { [weak self] in
            self?.startHosting()
        }
        network.onMessageFromHost = { [weak self] message in
            self?.receiveFromHost(message)
        }
        network.onMessageFromPlayer = { [weak self] message, playerID in
            self?.engine?.handle(message, from: playerID)
        }
        network.onPlayerLeft = { [weak self] playerID in
            self?.engine?.playerLeft(playerID)
        }
    }

    // MARK: - Players

    var isHost: Bool { network.isHost }

    var players: [Player] {
        network.players.map { Player(id: $0.id.uuidString, name: $0.name) }
    }

    var me: Player {
        let myID = network.myID.uuidString
        return players.first { $0.id == myID } ?? Player(id: myID, name: "")
    }

    // MARK: - Host

    // Hands out the roles. Each phone receives its own role only.
    private func startHosting() {
        let engine = GameHostEngine(players: players,
                                    gangChooseDuration: gangChooseDuration) { [weak network] message, playerIDs in
            network?.send(message, to: playerIDs)
        }
        self.engine = engine
        engine.startGame()
    }

    // MARK: - Messages from the host

    private func receiveFromHost(_ message: GameMessage) {
        switch message {
        case .roleAssignment(let assignment):
            myAssignment = assignment
        case .nightStarted:
            onNightStarted?()
        case .gangChoicesUpdate(let update):
            onGangChoicesChanged?(update)
        case .gangResult(let result):
            onGangResult?(result)
        case .roleUnderstood, .gangRoundStarted, .gangChoice:
            break // Only the host receives these
        }
    }

    // MARK: - Messages to the host

    func sendRoleUnderstood() {
        network.sendToHost(.roleUnderstood)
    }

    func startGangRound() {
        network.sendToHost(.gangRoundStarted(playerID: me.id))
    }

    func sendGangChoice(_ choice: GangChoice) {
        network.sendToHost(.gangChoice(choice))
    }
}
