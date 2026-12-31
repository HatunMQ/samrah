import GameKit
import SwiftUI

// Connects the welcome screens, home, settings, and how to play to the lobby
struct AppFlowView: View {
    private enum Step {
        case splash
        case welcome
        case profile
        case home
        case settings
        case howToPlay
        case lobby
    }

    @State private var profileViewModel = ProfileViewModel()
    @State private var step: Step = .splash

    var body: some View {
        screen
            .task { GameCenterService.shared.signIn() }
            // A friend's invitation opens the lobby, once the player has a name
            .onChange(of: GameCenterService.shared.invitedMatch) { openInvitation() }
            .onChange(of: step) { openInvitation() }
    }

    private func openInvitation() {
        guard GameCenterService.shared.invitedMatch != nil,
              [.home, .settings, .howToPlay].contains(step) else { return }
        step = .lobby
    }

    @ViewBuilder
    private var screen: some View {
        switch step {
        case .splash:
            SplashView(onFinished: {
                // Returning players go straight to the home screen
                step = profileViewModel.hasProfile ? .home : .welcome
            })
        case .welcome:
            WelcomeView(onStart: { step = .profile })
        case .profile:
            ProfileView(viewModel: profileViewModel,
                        onSaved: { step = .home },
                        onBack: { step = .welcome })
        case .home:
            HomeView(profile: profileViewModel.profile,
                     onSettings: { step = .settings },
                     onHowToPlay: { step = .howToPlay },
                     onStartGame: { step = .lobby })
        case .settings:
            SettingsView(profileViewModel: profileViewModel,
                         onClose: { step = .home })
        case .howToPlay:
            HowToPlayView(onClose: { step = .home })
        case .lobby:
            LobbyFlowView(onHome: { step = .home })
        }
    }
}

#Preview {
    AppFlowView()
        .environment(\.layoutDirection, .rightToLeft)
}
