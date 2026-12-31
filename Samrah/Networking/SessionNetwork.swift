import Foundation
import GameKit
import Network
import Observation

// Connects the phones. The host's phone acts as the server.
@MainActor
@Observable
final class SessionNetwork {
    typealias Stack = Coder<SessionMessage, SessionMessage, NetworkJSONCoder>
    typealias Connection = NetworkConnection<Stack>

    private(set) var code = ""
    private(set) var players: [SessionPlayer] = []
    private(set) var isHost = false
    private(set) var hasStarted = false
    private(set) var hasEnded = false
    // The player whose phone plays Fahd's voice for the room
    private(set) var narratorID: UUID?

    let myID = UUID()

    @ObservationIgnored private var networkTask: Task<Void, Never>?
    // Used by the host only: one connection for each player
    @ObservationIgnored private var connections: [UUID: Connection] = [:]
    // Used by players only: the connection to the host
    @ObservationIgnored private var hostConnection: Connection?
    // The last message in line, so messages always leave in order
    @ObservationIgnored private var lastSend: Task<Void, Never>?

    // Game Center: friends invited by message, from any network
    @ObservationIgnored private var online: OnlineMatch?
    // Host only: Game Center ID to session player
    @ObservationIgnored private var onlinePlayers: [String: UUID] = [:]
    // Players only: the host's Game Center ID
    @ObservationIgnored private var onlineHostID: String?

    // The game listens to these
    @ObservationIgnored var onHostStart: (() -> Void)?
    @ObservationIgnored var onMessageFromHost: ((GameMessage) -> Void)?
    @ObservationIgnored var onMessageFromPlayer: ((GameMessage, String) -> Void)?
    @ObservationIgnored var onPlayerLeft: ((String) -> Void)?

    // Must match "Bonjour services" in the Info tab
    nonisolated private static let serviceType = "_samrah._tcp"

    // MARK: - Host

    func createSession() {
        leave()
        isHost = true
        code = String(Int.random(in: 1000...9999))
        players = [makeMe(isHost: true)]
        networkTask = Task { await advertise() }
    }

    func startGame(narratorID: UUID) {
        guard isHost, !hasStarted else { return }
        self.narratorID = narratorID
        hasStarted = true
        send(.startGame(narratorID: narratorID), on: Array(connections.values))
        online?.send(.startGame(narratorID: narratorID), to: Array(onlinePlayers.keys))
        onHostStart?()
    }

    // Announces the session with its code, and handles every player who connects
    private func advertise() async {
        var record = NWTXTRecord()
        record["code"] = code

        do {
            try await NetworkListener(
                for: .bonjour(name: "samrah-\(code)", type: Self.serviceType, txtRecord: record),
                using: .parameters { Self.makeStack() }.peerToPeerIncluded(true)
            )
            .run { connection in
                await self.handlePlayer(on: connection)
            }
        } catch {
            print("Listener error: \(error)")
        }

        if !Task.isCancelled {
            hasEnded = true
        }
    }

    // Runs for as long as one player stays connected
    private func handlePlayer(on connection: Connection) async {
        var playerID: UUID?

        do {
            for try await (message, _) in connection.messages {
                switch message {
                case .join(let player) where !hasStarted:
                    playerID = player.id
                    connections[player.id] = connection
                    players.removeAll { $0.id == player.id }
                    players.append(player)
                    sendPlayersToAll()
                case .game(let gameMessage):
                    if let playerID {
                        onMessageFromPlayer?(gameMessage, playerID.uuidString)
                    }
                default:
                    break
                }
            }
        } catch {
            print("Player connection error: \(error)")
        }

        // The player left or lost connection
        if let playerID, connections[playerID]?.id == connection.id {
            connections[playerID] = nil
            players.removeAll { $0.id == playerID }
            sendPlayersToAll()
            onPlayerLeft?(playerID.uuidString)
        }
    }

    private func sendPlayersToAll() {
        send(.players(players), on: Array(connections.values))
        // Everyone in the Game Center match, so invited friends know who to join
        online?.send(.players(players))
    }

    // Host to chosen players. The host's own phone gets it without the network.
    func send(_ message: GameMessage, to playerIDs: [String]) {
        let targets = connections.filter { playerIDs.contains($0.key.uuidString) }
        send(.game(message), on: Array(targets.values))

        let onlineTargets = onlinePlayers.filter { playerIDs.contains($0.value.uuidString) }
        if !onlineTargets.isEmpty {
            online?.send(.game(message), to: Array(onlineTargets.keys))
        }

        if playerIDs.contains(myID.uuidString) {
            onMessageFromHost?(message)
        }
    }

    // MARK: - Player

    // Returns true once the host lets the player in
    func join(code: String) async -> Bool {
        leave()

        guard let endpoint = await Self.findSession(code: code) else { return false }

        self.code = code
        let connection = NetworkConnection(
            to: endpoint,
            using: .parameters { Self.makeStack() }.peerToPeerIncluded(true)
        )
        hostConnection = connection
        networkTask = Task { await listenToHost(on: connection) }

        // Waits up to 15 seconds for the host's reply
        for _ in 0..<150 {
            if !players.isEmpty { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }

        leave()
        return false
    }

    private func listenToHost(on connection: Connection) async {
        do {
            try await connection.send(SessionMessage.join(makeMe(isHost: false)))

            for try await (message, _) in connection.messages {
                switch message {
                case .players(let list):
                    players = list
                case .startGame(let narratorID):
                    self.narratorID = narratorID
                    hasStarted = true
                case .game(let gameMessage):
                    onMessageFromHost?(gameMessage)
                case .join:
                    break
                }
            }
        } catch {
            print("Host connection error: \(error)")
        }

        // The host left or the connection was lost
        if !Task.isCancelled {
            hasEnded = true
        }
    }

    // Player to host. On the host's own phone it goes straight to the game.
    func sendToHost(_ message: GameMessage) {
        if isHost {
            onMessageFromPlayer?(message, myID.uuidString)
        } else if let hostConnection {
            send(.game(message), on: [hostConnection])
        } else if let online, let onlineHostID {
            online.send(.game(message), to: [onlineHostID])
        }
    }

    // Searches for 20 seconds, then gives up
    nonisolated private static func findSession(code: String) async -> Bonjour.Endpoint? {
        await withTaskGroup(of: Bonjour.Endpoint?.self) { group in
            group.addTask {
                try? await browse(code: code)
            }
            group.addTask {
                try? await Task.sleep(for: .seconds(20))
                return nil
            }

            let endpoint = await group.next() ?? nil
            group.cancelAll()
            return endpoint
        }
    }

    // Looks at nearby sessions until one has the same code
    nonisolated private static func browse(code: String) async throws -> Bonjour.Endpoint {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true

        return try await NetworkBrowser(
            for: .bonjour(serviceType, includeTxtRecord: true),
            using: parameters
        )
        .run { endpoints in
            if let endpoint = endpoints.first(where: { $0.txtRecord["code"] == code }) {
                return .finish(endpoint)
            }
            return .continue
        }
    }

    // MARK: - Game Center: host

    /// The Game Center match, so the host can invite more friends into it
    var onlineMatch: GKMatch? { online?.match }

    /// Friends who accepted the host's invitation join the same session as nearby players
    func addOnlineMatch(_ match: GKMatch) {
        guard isHost else { return }
        if online?.match !== match {
            online?.disconnect()
            let online = OnlineMatch(match: match)
            online.onMessage = { [weak self] message, senderID in
                self?.receiveOnline(message, from: senderID)
            }
            online.onConnected = { [weak self] _ in
                self?.sendPlayersToAll()
            }
            online.onDisconnected = { [weak self] senderID in
                self?.onlinePlayerLeft(senderID)
            }
            self.online = online
        }
        // Tells everyone who is in. Each friend answers with "let me in".
        sendPlayersToAll()
    }

    private func receiveOnline(_ message: SessionMessage, from senderID: String) {
        switch message {
        case .join(let player) where !hasStarted:
            onlinePlayers[senderID] = player.id
            players.removeAll { $0.id == player.id }
            players.append(player)
            sendPlayersToAll()
        case .game(let gameMessage):
            if let playerID = onlinePlayers[senderID] {
                onMessageFromPlayer?(gameMessage, playerID.uuidString)
            }
        default:
            break
        }
    }

    private func onlinePlayerLeft(_ senderID: String) {
        guard let playerID = onlinePlayers.removeValue(forKey: senderID) else { return }
        players.removeAll { $0.id == playerID }
        sendPlayersToAll()
        onPlayerLeft?(playerID.uuidString)
    }

    // MARK: - Game Center: player

    /// Joins the session of the friend who sent the invitation
    func joinOnline(_ match: GKMatch) {
        leave()
        let online = OnlineMatch(match: match)
        online.onMessage = { [weak self] message, senderID in
            self?.receiveFromOnlineHost(message, from: senderID)
        }
        online.onConnected = { [weak self] _ in
            self?.askOnlineHostToJoin()
        }
        online.onDisconnected = { [weak self] senderID in
            // The host left, so the session is over
            if senderID == self?.onlineHostID {
                self?.hasEnded = true
            }
        }
        self.online = online
        askOnlineHostToJoin()
    }

    // Until the host answers, the player doesn't know which phone is the host, so it asks everyone
    private func askOnlineHostToJoin() {
        guard !isHost, !hasStarted else { return }
        let hostIDs = onlineHostID.map { [$0] }
        online?.send(.join(makeMe(isHost: false)), to: hostIDs)
    }

    private func receiveFromOnlineHost(_ message: SessionMessage, from senderID: String) {
        switch message {
        case .players(let list):
            // Only the host sends the list
            onlineHostID = senderID
            players = list
            if !list.contains(where: { $0.id == myID }) {
                askOnlineHostToJoin()
            }
        case .startGame(let narratorID):
            self.narratorID = narratorID
            hasStarted = true
        case .game(let gameMessage):
            onMessageFromHost?(gameMessage)
        case .join:
            break // Only the host lets players in
        }
    }

    // MARK: - Shared

    // Each message waits for the one before it, so they arrive in order
    private func send(_ message: SessionMessage, on targets: [Connection]) {
        let previous = lastSend
        lastSend = Task {
            await previous?.value
            for connection in targets {
                try? await connection.send(message)
            }
        }
    }

    // Closes every connection and resets the session
    func leave() {
        networkTask?.cancel()
        networkTask = nil
        lastSend?.cancel()
        lastSend = nil
        hostConnection = nil
        connections = [:]
        online?.disconnect()
        online = nil
        onlinePlayers = [:]
        onlineHostID = nil
        players = []
        code = ""
        isHost = false
        hasStarted = false
        hasEnded = false
        narratorID = nil
    }

    // The name and picture saved on this phone
    private func makeMe(isHost: Bool) -> SessionPlayer {
        let profile = ProfileStore().load()
        return SessionPlayer(id: myID,
                             name: profile.cleanName,
                             avatar: profile.avatar.imageName,
                             isHost: isHost)
    }
    
    
    // Messages travel as JSON over TCP. Keepalive notices phones that disappear.
    nonisolated private static func makeStack() -> Stack {
        Coder(SessionMessage.self, using: .json) {
            TCP()
                .keepalive(idleTimeInSeconds: 5, count: 3, intervalInSeconds: 2)
        }
    }
}
