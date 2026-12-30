import SwiftUI

// Announces whose turn it is. Every player sees this screen.
struct RoleCallView: View {
    let roleName: String
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            onLeave: onLeave
        ) {
            ScreenTitle(text: "جاء دور \(roleName)")
            Spacer().frame(height: 24)
            ScreenBody(text: "إذا هذا دورك اتبع التعليمات على جوالك، والباقين خلّوكم نايمين")
        } buttons: {
            EmptyView()
        }
    }
}
