import SwiftUI

// Connects the lobby screens. The screens don't know what comes next.
struct LobbyFlowView: View {
    let onHome: () -> Void
    let onStartGame: () -> Void

    private enum Step {
        case start
        case join
        case hostLobby
        case guestLobby
    }

    // One connection shared by all lobby screens
    @State private var network = SessionNetwork()
    @State private var step: Step = .start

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
                      onStartGame: onStartGame)
        case .guestLobby:
            LobbyView(network: network,
                      isHost: false,
                      onLeave: { step = .start },
                      onStartGame: onStartGame)
        }
    }
}

#Preview {
    LobbyFlowView(onHome: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
}
