import GameKit
import SwiftUI
import UIKit

// Connects the lobby screens to the game. The screens don't know what comes next.
struct LobbyFlowView: View {
    let onHome: () -> Void

    private enum Step {
        case start
        case join
        case hostLobby
        case guestLobby
        case game
        case left
    }

    // One connection shared by the lobby and the game
    @State private var network: SessionNetwork
    @State private var gameSession: NetworkGameSession
    @State private var step: Step = .start

    // Extra time from iOS while the player is in another app
    @State private var extraTime: UIBackgroundTaskIdentifier = .invalid
    @Environment(\.scenePhase) private var scenePhase

    init(onHome: @escaping () -> Void) {
        self.onHome = onHome
        let network = SessionNetwork()
        _network = State(initialValue: network)
        _gameSession = State(initialValue: NetworkGameSession(network: network))
    }

    var body: some View {
        screen
            // A friend's invitation can arrive at any time before the game
            .task { acceptInvitation() }
            .onChange(of: GameCenterService.shared.invitedMatch) {
                acceptInvitation()
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .background: askForExtraTime()
                case .active: endExtraTime()
                default: break
                }
            }
            .onDisappear { endExtraTime() }
    }

    @ViewBuilder
    private var screen: some View {
        switch step {
        case .start:
            SessionStartView(onCreate: { step = .hostLobby },
                             onJoin: { step = .join },
                             onBack: onHome)
        case .join:
            JoinSessionView(network: network,
                            onJoined: { step = .guestLobby },
                            onBack: { step = .start },
                            onHome: onHome)
        case .hostLobby:
            LobbyView(network: network,
                      isHost: true,
                      onLeave: { step = .start },
                      onStartGame: { step = .game })
        case .guestLobby:
            LobbyView(network: network,
                      isHost: false,
                      onLeave: { step = .start },
                      onStartGame: { step = .game })
        case .game:
            game
        case .left:
            SamrahDialog(title: "طلعت من الجلسة",
                         message: "نلتقي في سمرة ثانية!") {
                Button("الرئيسية", action: onHome)
                    .buttonStyle(.gold)
                    .accessibilityHint("يرجعك للصفحة الرئيسية")
            }
        }
    }

    @ViewBuilder
    private var game: some View {
        if network.hasEnded {
            SamrahDialog(title: "انتهت الجلسة",
                         message: "المضيف طلع أو انقطع الاتصال") {
                Button("رجوع") {
                    closeSession()
                    step = .start
                }
                .buttonStyle(.gold)
                .accessibilityHint("يرجعك لصفحة الجلسات")
            }
            .onAppear { NarratorPlayer.shared.stop() }
        } else {
            GameFlowView(session: gameSession,
                         onLeaveConfirmed: {
                             closeSession()
                             step = .left
                         },
                         onHome: {
                             closeSession()
                             onHome()
                         })
        }
    }

    /// Joins the session of the friend who sent the invitation, unless a game is going on
    private func acceptInvitation() {
        guard step != .game,
              let match = GameCenterService.shared.takeInvitedMatch() else { return }
        gameSession.stop()
        network.joinOnline(match)
        step = .guestLobby
    }

    /// Keeps the session connected for a short while after the player leaves the app
    private func askForExtraTime() {
        endExtraTime()
        extraTime = UIApplication.shared.beginBackgroundTask(withName: "Keep session") {
            // The time is up, and iOS asks us to finish
            endExtraTime()
        }
    }

    private func endExtraTime() {
        guard extraTime != .invalid else { return }
        UIApplication.shared.endBackgroundTask(extraTime)
        extraTime = .invalid
    }

    private func closeSession() {
        gameSession.stop()
        network.leave()
    }
}

#Preview {
    LobbyFlowView(onHome: { })
        .environment(\.layoutDirection, .rightToLeft)
}
