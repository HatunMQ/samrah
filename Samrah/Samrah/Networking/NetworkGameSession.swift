import Foundation

// Connects the game screens to the session network
@MainActor
final class NetworkGameSession: GameSessionService {
    let gangChooseDuration = 45
    let soloChooseDuration = 45
    private(set) var myAssignment: RoleAssignment
    
    var onMessage: ((GameMessage) -> Void)?
    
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
    
    var narratorID: String? { network.narratorID?.uuidString }
    
    var players: [Player] {
        network.players.map { Player(id: $0.id.uuidString, name: $0.name, avatar: $0.avatar) }    }
    
    var me: Player {
        let myID = network.myID.uuidString
        return players.first { $0.id == myID } ?? Player(id: myID, name: "")
    }
    
    // MARK: - Host
    
    // Hands out the roles. Each phone receives its own role only.
    private func startHosting() {
        stop()
        let engine = GameHostEngine(players: players,
                                    gangChooseDuration: gangChooseDuration,
                                    soloChooseDuration: soloChooseDuration) { [weak network] message, playerIDs in
            network?.send(message, to: playerIDs)
        }
        self.engine = engine
        engine.startGame()
    }
    
    // Stops the host's timers when the game is over
    func stop() {
        engine?.stop()
        engine = nil
    }
    
    // MARK: - Messages
    
    private func receiveFromHost(_ message: GameMessage) {
        if case .roleAssignment(let assignment) = message {
            myAssignment = assignment
        } else {
            onMessage?(message)
        }
    }
    
    func sendToHost(_ message: GameMessage) {
        network.sendToHost(message)
    }
}
