import Observation

@MainActor
@Observable
final class NearbySessionsViewModel {
    enum Phase {
        case looking
        case joining
        case failed
    }

    private let network: SessionNetwork
    private(set) var phase: Phase = .looking
    // The session the player pressed
    private(set) var chosenSession: NearbySession?

    init(network: SessionNetwork) {
        self.network = network
    }

    var sessions: [NearbySession] { network.nearbySessions }

    /// Keeps the list up to date while the page is open
    func findSessions() async {
        await network.findNearbySessions()
    }

    // The player doesn't need to type the code
    func join(_ session: NearbySession) async -> Bool {
        guard phase == .looking else { return false }
        chosenSession = session
        phase = .joining

        let joined = await network.join(code: session.code)

        // After joining, it stays as it is, so the search doesn't start again
        if !joined { phase = .failed }
        return joined
    }

    func tryAgain() {
        chosenSession = nil
        phase = .looking
    }
}
