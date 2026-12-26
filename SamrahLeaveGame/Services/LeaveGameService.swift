import Foundation

// Bind the real service to the active session and signed-in player.
// Validate membership and transfer ownership atomically on the server.
@MainActor
protocol LeaveGameService {
    func leave() async throws
    func transferHostAndLeave(to playerID: String) async throws
    func closeSession() async throws
}

struct DemoLeaveService: LeaveGameService {
    var simulateFailure = false
    private func simulate() async throws {
        try await Task.sleep(for: .milliseconds(350))
        if simulateFailure { throw URLError(.notConnectedToInternet) }
    }
    func leave() async throws { try await simulate() }
    func transferHostAndLeave(to playerID: String) async throws { try await simulate() }
    func closeSession() async throws { try await simulate() }
}
