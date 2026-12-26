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

    // Temporary: use the player's real name and picture
    let myID = UUID()
    private let myName = "لاعب \(Int.random(in: 1...99))"
    private let myAvatar = ["avatar1", "avatar2"].randomElement() ?? "avatar1"

    @ObservationIgnored private var networkTask: Task<Void, Never>?
    // Used by the host only: one connection for each player
    @ObservationIgnored private var connections: [UUID: Connection] = [:]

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

    func startGame() {
        guard isHost else { return }
        hasStarted = true
        Task { await sendToAll(.startGame) }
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
                if case .join(let player) = message, !hasStarted {
                    playerID = player.id
                    connections[player.id] = connection
                    players.removeAll { $0.id == player.id }
                    players.append(player)
                    await sendToAll(.players(players))
                }
            }
        } catch {
            print("Player connection error: \(error)")
        }

        // The player left or lost connection
        if let playerID, connections[playerID]?.id == connection.id {
            connections[playerID] = nil
            players.removeAll { $0.id == playerID }
            await sendToAll(.players(players))
        }
    }

    private func sendToAll(_ message: SessionMessage) async {
        for connection in connections.values {
            try? await connection.send(message)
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
        networkTask = Task { await listenToHost(on: connection) }

        // Waits up to 5 seconds for the host's reply
        for _ in 0..<50 {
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
                case .startGame:
                    hasStarted = true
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

    // Searches for 10 seconds, then gives up
    nonisolated private static func findSession(code: String) async -> Bonjour.Endpoint? {
        await withTaskGroup(of: Bonjour.Endpoint?.self) { group in
            group.addTask {
                try? await browse(code: code)
            }
            group.addTask {
                try? await Task.sleep(for: .seconds(10))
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

    // MARK: - Shared

    // Closes every connection and resets the session
    func leave() {
        networkTask?.cancel()
        networkTask = nil
        connections = [:]
        players = []
        code = ""
        isHost = false
        hasStarted = false
        hasEnded = false
    }

    private func makeMe(isHost: Bool) -> SessionPlayer {
        SessionPlayer(id: myID, name: myName, avatar: myAvatar, isHost: isHost)
    }

    // Messages travel as JSON over TCP. Keepalive notices phones that disappear.
    nonisolated private static func makeStack() -> Stack {
        Coder(SessionMessage.self, using: .json) {
            TCP()
                .keepalive(idleTimeInSeconds: 5, count: 3, intervalInSeconds: 2)
        }
    }
}
