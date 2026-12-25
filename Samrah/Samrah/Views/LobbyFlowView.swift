import SwiftUI

struct LobbyFlowView: View {
    let onHome: () -> Void
    let onStartGame: () -> Void

    private enum Step {
        case start
        case join
        case hostLobby
        case guestLobby
    }

    @State private var step: Step = .start

    var body: some View {
        switch step {
        case .start:
            SessionStartView(onCreate: { step = .hostLobby },
                             onJoin: { step = .join },
                             onBack: onHome)
        case .join:
            JoinSessionView(onJoined: { step = .guestLobby },
                            onBack: { step = .start },
                            onHome: onHome)
        case .hostLobby:
            LobbyView(isHost: true,
                      onLeave: { step = .start },
                      onStartGame: onStartGame)
        case .guestLobby:
            LobbyView(isHost: false,
                      onLeave: { step = .start },
                      onStartGame: onStartGame)
        }
    }
}

#Preview {
    LobbyFlowView(onHome: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
}
