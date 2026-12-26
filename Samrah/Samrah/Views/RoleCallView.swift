import SwiftUI

// Announces whose turn it is. Every player sees this screen.
struct RoleCallView: View {
    @Environment(GameStore.self) private var store
    let roleName: String
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            round: store.round,
            onLeave: onLeave
        ) {
            ScreenTitle(text: "جاء دور \(roleName)")
            Spacer().frame(height: 24)
            ScreenBody(text: "انتظروا إشارة فهد. التعليمات توصل لصاحب الدور على جواله بس")
        } buttons: {
            GameButton(title: "إعادة النداء") { store.replayNarration() }
        }
    }
}
