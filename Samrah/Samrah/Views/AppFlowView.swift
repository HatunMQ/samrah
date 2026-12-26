import SwiftUI

// Connects the welcome screens, home, and settings to the lobby
struct AppFlowView: View {
    private enum Step {
        case splash
        case welcome
        case profile
        case home
        case settings
        case lobby
    }

    @State private var profileViewModel = ProfileViewModel()
    @State private var step: Step = .splash

    var body: some View {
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
            // Temporary: how to play is not linked yet
            HomeView(profile: profileViewModel.profile,
                     onSettings: { step = .settings },
                     onHowToPlay: { },
                     onStartGame: { step = .lobby })
        case .settings:
            SettingsView(profileViewModel: profileViewModel,
                         onClose: { step = .home })
        case .lobby:
            LobbyFlowView(onHome: { step = .home })
        }
    }
}

#Preview {
    AppFlowView()
        .environment(\.layoutDirection, .rightToLeft)
}
