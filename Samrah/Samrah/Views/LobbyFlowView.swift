import SwiftUI

// Connects the lobby screens to the game. The screens don't know what comes next.
struct LobbyFlowView: View {
    let onHome: () -> Void

    private enum Step {
        case start
        case join
        case hostLobby
        case guestLobby
        case game
    }

    // One connection shared by the lobby and the game
    @State private var network: SessionNetwork
    @State private var gameSession: NetworkGameSession
    @State private var step: Step = .start

    init(onHome: @escaping () -> Void) {
        self.onHome = onHome
        let network = SessionNetwork()
        _network = State(initialValue: network)
        _gameSession = State(initialValue: NetworkGameSession(network: network))
    }

    var body: some View {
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
        }
    }

    @ViewBuilder
    private var game: some View {
        if network.hasEnded {
            SamrahDialog(title: "انتهت الجلسة",
                         message: "المضيف طلع أو انقطع الاتصال") {
                Button("رجوع", action: leaveGame)
                    .buttonStyle(.gold)
            }
            .onAppear { NarratorPlayer.shared.stop() }
        } else {
            GameFlowView(session: gameSession,
                         onLeaveConfirmed: leaveGame,
                         onHome: {
                             leaveGame()
                             onHome()
                         })
        }
    }

    private func leaveGame() {
        gameSession.stop()
        network.leave()
        step = .start
    }
}

#Preview {
    LobbyFlowView(onHome: { })
        .environment(\.layoutDirection, .rightToLeft)
}
