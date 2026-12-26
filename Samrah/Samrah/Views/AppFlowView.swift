import SwiftUI

// Connects the welcome screens and the home screen to the lobby
struct AppFlowView: View {
    private enum Step {
        case welcome
        case profile
        case home
        case lobby
    }

    @State private var profileViewModel: ProfileViewModel
    @State private var step: Step

    init() {
        let profileViewModel = ProfileViewModel()
        _profileViewModel = State(initialValue: profileViewModel)
        // Returning players go straight to the home screen
        _step = State(initialValue: profileViewModel.hasProfile ? .home : .welcome)
    }

    var body: some View {
        switch step {
        case .welcome:
            WelcomeView(onStart: { step = .profile })
        case .profile:
            ProfileView(viewModel: profileViewModel,
                        onSaved: { step = .home },
                        onBack: { step = .welcome })
        case .home:
            // Temporary: settings and how to play are not linked yet
            HomeView(profile: profileViewModel.profile,
                     onSettings: { },
                     onHowToPlay: { },
                     onStartGame: { step = .lobby })
        case .lobby:
            LobbyFlowView(onHome: { step = .home })
        }
    }
}

#Preview {
    AppFlowView()
        .environment(\.layoutDirection, .rightToLeft)
}
