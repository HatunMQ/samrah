import Foundation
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
    // Sessions around this phone, for the "nearby sessions" page
    private(set) var nearbySessions: [NearbySession] = []

    let myID = UUID()

    @ObservationIgnored private var networkTask: Task<Void, Never>?
    // Used by the host only: announces the session to nearby phones
    @ObservationIgnored private var listener: NetworkListener<Stack>?
    // Used by the host only: one connection for each player
    @ObservationIgnored private var connections: [UUID: Connection] = [:]
    // Used by players only: the connection to the host
    @ObservationIgnored private var hostConnection: Connection?
    // Used by players only: the host let this phone in, on the current connection
    @ObservationIgnored private var isInside = false
    // The last message in line, so messages always leave in order
    @ObservationIgnored private var lastSend: Task<Void, Never>?

    // The game listens to these
    @ObservationIgnored var onHostStart: (() -> Void)?
    @ObservationIgnored var onMessageFromHost: ((GameMessage) -> Void)?
    @ObservationIgnored var onMessageFromPlayer: ((GameMessage, String) -> Void)?
    @ObservationIgnored var onPlayerLeft: ((String) -> Void)?

    // Must match "Bonjour services" in the Info tab
    nonisolated private static let serviceType = "_samrah._tcp"
    // The session's name on the network is this and its code, like "samrah-4821"
    nonisolated private static let namePrefix = "samrah-"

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
        // Hides the session from nearby phones. The players inside stay connected.
        listener?.service = nil
        send(.startGame(narratorID: narratorID), on: Array(connections.values))
        onHostStart?()
    }

    // Announces the session with its code and host, and handles every player who connects
    private func advertise() async {
        var record = NWTXTRecord()
        if let host = players.first {
            // Nearby phones show these. The record has little space, so a long name is cut.
            record["host"] = String(host.name.prefix(40))
            record["avatar"] = host.avatar
        }

        do {
            let listener = try NetworkListener(
                for: .bonjour(name: Self.namePrefix + code, type: Self.serviceType, txtRecord: record),
                using: .parameters { Self.makeStack() }.peerToPeerIncluded(true)
            )
            self.listener = listener
            try await listener.run { connection in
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
    }

    // Host to chosen players. The host's own phone gets it without the network.
    func send(_ message: GameMessage, to playerIDs: [String]) {
        let targets = connections.filter { playerIDs.contains($0.key.uuidString) }
        send(.game(message), on: Array(targets.values))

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
        networkTask = Task { await stayInSession(code: code, at: endpoint) }

        // Waits up to 15 seconds for the host's reply
        for _ in 0..<150 {
            if !players.isEmpty { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }

        leave()
        return false
    }

    // Runs for as long as the player is in the session.
    // Before the game starts, a lost connection is opened again by itself.
    private func stayInSession(code: String, at firstEndpoint: Bonjour.Endpoint) async {
        var endpoint = firstEndpoint
        var failedTries = 0

        while !Task.isCancelled {
            await connect(to: endpoint)
            if Task.isCancelled { return }

            failedTries = isInside ? 0 : failedTries + 1
            // Once the game starts, the host doesn't let anyone back in
            if hasStarted || failedTries == 3 { break }

            try? await Task.sleep(for: .seconds(1))
            guard let found = await Self.findSession(code: code) else { break }
            endpoint = found
        }

        // The host left, or the connection couldn't be opened again
        if !Task.isCancelled {
            hasEnded = true
        }
    }

    // Opens one connection, and returns when it is lost
    private func connect(to endpoint: Bonjour.Endpoint) async {
        let connection = NetworkConnection(
            to: endpoint,
            using: .parameters { Self.makeStack() }.peerToPeerIncluded(true)
        )
        hostConnection = connection
        isInside = false

        let listening = Task { await listenToHost(on: connection) }
        // Gives up if the host doesn't answer in 15 seconds
        let timeLimit = Task {
            try? await Task.sleep(for: .seconds(15))
            if !Task.isCancelled && !isInside { listening.cancel() }
        }
        await withTaskCancellationHandler {
            await listening.value
        } onCancel: {
            listening.cancel()
        }
        timeLimit.cancel()
    }

    private func listenToHost(on connection: Connection) async {
        do {
            try await connection.send(SessionMessage.join(makeMe(isHost: false)))

            for try await (message, _) in connection.messages {
                switch message {
                case .players(let list):
                    isInside = true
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
    }

    // Player to host. On the host's own phone it goes straight to the game.
    func sendToHost(_ message: GameMessage) {
        if isHost {
            onMessageFromPlayer?(message, myID.uuidString)
        } else if let hostConnection {
            send(.game(message), on: [hostConnection])
        }
    }

    // MARK: - Nearby sessions

    /// Keeps the list of nearby sessions up to date until its task is cancelled
    func findNearbySessions() async {
        nearbySessions = []

        while !Task.isCancelled {
            do {
                try await NetworkBrowser(
                    for: .bonjour(Self.serviceType, includeTxtRecord: true),
                    using: Self.makeBrowserParameters()
                )
                .run { endpoints in
                    self.showNearbySessions(endpoints)
                }
            } catch {
                print("Browser error: \(error)")
            }
            // It can stop before the player allows the local network, so it tries again
            try? await Task.sleep(for: .seconds(2))
        }
    }

    private func showNearbySessions(_ endpoints: [Bonjour.Endpoint]) {
        var sessions: [NearbySession] = []
        for endpoint in endpoints {
            // The same session can be found more than once, over Wi-Fi and directly
            guard let code = Self.sessionCode(of: endpoint),
                  !sessions.contains(where: { $0.code == code }) else { continue }
            // Without the host's details, the session still shows with its code
            sessions.append(NearbySession(code: code,
                                          hostName: endpoint.txtRecord["host"] ?? code,
                                          hostAvatar: endpoint.txtRecord["avatar"] ?? "avatar1"))
        }
        nearbySessions = sessions
    }

    // Reads the code from the session's name on the network
    nonisolated private static func sessionCode(of endpoint: Bonjour.Endpoint) -> String? {
        guard endpoint.name.hasPrefix(namePrefix) else { return nil }
        return String(endpoint.name.dropFirst(namePrefix.count))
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
        try await NetworkBrowser(
            for: .bonjour(serviceType, includeTxtRecord: true),
            using: makeBrowserParameters()
        )
        .run { endpoints in
            if let endpoint = endpoints.first(where: { sessionCode(of: $0) == code }) {
                return .finish(endpoint)
            }
            return .continue
        }
    }

    // Also finds phones that aren't on the same Wi-Fi network
    nonisolated private static func makeBrowserParameters() -> NWParameters {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        return parameters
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
        isInside = false
        listener = nil
        connections = [:]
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
    // It waits about 2 minutes, because a direct connection can go quiet for a while.
    nonisolated private static func makeStack() -> Stack {
        Coder(SessionMessage.self, using: .json) {
            TCP()
                .keepalive(idleTimeInSeconds: 10, count: 11, intervalInSeconds: 10)
        }
    }
}
