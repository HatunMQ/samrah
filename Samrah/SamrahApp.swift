import SwiftUI

@main
struct SamrahApp: App {

    var body: some Scene {

        WindowGroup {
            RootView()
        }
    }
}

// MARK: - Root View

struct RootView: View {

    @StateObject private var model = SamrahViewModel()

    var body: some View {

        ZStack {

            Color.night
                .ignoresSafeArea()

            switch model.screen {

            case .splash:

                SplashView()

            case .welcome:

                WelcomeView()

            case .setup:

                ProfileView()

            case .home:

                HomeView()
            }
        }
        .fullScreenCover(item: $model.sheet) { item in

            switch item {

            case .settings:

                SettingsView()
                    .environmentObject(model)
            }
        }
        .environmentObject(model)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(
            \.locale,
            Locale(identifier: "ar_SA")
        )
        .preferredColorScheme(.dark)
    }
}

// MARK: - Preview

#Preview {

    RootView()
}
