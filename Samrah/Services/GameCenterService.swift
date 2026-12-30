import Foundation
import GameKit
import Observation
import UIKit

// Game Center: sign in, invite friends by message, and answer invitations.
// Apple runs the servers, so there is nothing to pay for and nothing that expires.
@MainActor
@Observable
final class GameCenterService {
    static let shared = GameCenterService()

    enum InviteResult {
        case opened
        // The player has to sign in to Game Center in the Settings app first
        case needsSignIn
    }

    private(set) var isSignedIn = false
    /// A session the player joined from an invitation. The lobby takes it.
    private(set) var invitedMatch: GKMatch?

    @ObservationIgnored private let delegate = GameCenterDelegate()
    @ObservationIgnored private var signInController: UIViewController?
    @ObservationIgnored private var onHostMatch: ((GKMatch) -> Void)?
    @ObservationIgnored private var isListening = false

    private init() {
        delegate.service = self
    }

    // MARK: - Sign in

    /// Called once when the app opens. Shows nothing until the player asks to invite.
    func signIn() {
        GKLocalPlayer.local.authenticateHandler = { controller, _ in
            nonisolated(unsafe) let controller = controller
            Task { @MainActor in
                GameCenterService.shared.signInChanged(controller)
            }
        }
    }

    private func signInChanged(_ controller: UIViewController?) {
        signInController = controller
        isSignedIn = GKLocalPlayer.local.isAuthenticated
        if isSignedIn && !isListening {
            isListening = true
            GKLocalPlayer.local.register(delegate)
        }
    }

    // MARK: - Host: invite friends

    /// Opens Apple's invite screen. Friends who accept join the same session.
    func invitePlayers(addingTo existing: GKMatch?, onMatch: @escaping (GKMatch) -> Void) -> InviteResult {
        guard GKLocalPlayer.local.isAuthenticated else {
            if let signInController {
                present(signInController)
                return .opened
            }
            return .needsSignIn
        }
        guard let controller = GKMatchmakerViewController(matchRequest: Self.matchRequest()) else {
            return .needsSignIn
        }
        if let existing {
            controller.addPlayers(to: existing)
        }
        controller.matchmakingMode = .inviteOnly
        controller.canStartWithMinimumPlayers = true
        controller.matchmakerDelegate = delegate
        onHostMatch = onMatch
        present(controller)
        return .opened
    }

    private static func matchRequest() -> GKMatchRequest {
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = GKMatchRequest.maxPlayersAllowedForMatch(of: .peerToPeer)
        request.inviteMessage = "تعال العب معنا سمرة!"
        return request
    }

    // MARK: - Player: answer an invitation

    fileprivate func accept(_ invite: GKInvite) {
        onHostMatch = nil
        guard let controller = GKMatchmakerViewController(invite: invite) else { return }
        controller.matchmakerDelegate = delegate
        present(controller)
    }

    /// The lobby takes the match once, then it is cleared
    func takeInvitedMatch() -> GKMatch? {
        defer { invitedMatch = nil }
        return invitedMatch
    }

    // MARK: - Apple's invite screen

    fileprivate func found(_ match: GKMatch, from controller: UIViewController) {
        controller.dismiss(animated: true)
        if let onHostMatch {
            self.onHostMatch = nil
            onHostMatch(match)
        } else {
            invitedMatch = match
        }
    }

    fileprivate func closed(_ controller: UIViewController, error: Error? = nil) {
        if let error { print("Game Center error: \(error)") }
        onHostMatch = nil
        controller.dismiss(animated: true)
    }

    private func present(_ controller: UIViewController) {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        guard var top = window?.rootViewController else { return }
        while let next = top.presentedViewController {
            top = next
        }
        top.present(controller, animated: true)
    }
}

// Game Center talks to an NSObject, so this passes its calls to the service
private final class GameCenterDelegate: NSObject, GKMatchmakerViewControllerDelegate, GKLocalPlayerListener {
    weak var service: GameCenterService?

    nonisolated func player(_ player: GKPlayer, didAccept invite: GKInvite) {
        nonisolated(unsafe) let invite = invite
        Task { @MainActor in
            self.service?.accept(invite)
        }
    }

    nonisolated func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFind match: GKMatch) {
        nonisolated(unsafe) let viewController = viewController
        nonisolated(unsafe) let match = match
        Task { @MainActor in
            self.service?.found(match, from: viewController)
        }
    }

    nonisolated func matchmakerViewControllerWasCancelled(_ viewController: GKMatchmakerViewController) {
        nonisolated(unsafe) let viewController = viewController
        Task { @MainActor in
            self.service?.closed(viewController)
        }
    }

    nonisolated func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFailWithError error: Error) {
        nonisolated(unsafe) let viewController = viewController
        Task { @MainActor in
            self.service?.closed(viewController, error: error)
        }
    }
}
