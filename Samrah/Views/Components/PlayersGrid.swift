import SwiftUI

// Arranges player cards in a grid. Used in the lobby and the game results.
struct PlayersGrid: View {
    let players: [PlayerCardItem]
    @Environment(\.dynamicTypeSize) private var typeSize
    
    // Two columns, or one when the user's text size is very large
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12),
              count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(players) { player in
                PlayerCard(name: player.name,
                           avatar: player.avatar,
                           subtitle: player.subtitle)
            }
        }
    }
}

#Preview("Default") {
    PlayersGrid(players: [
        PlayerCardItem(name: "فيصل", avatar: "avatar1", subtitle: "المضيف"),
        PlayerCardItem(name: "نورة", avatar: "avatar2"),
        PlayerCardItem(name: "سارة", avatar: "avatar2", subtitle: "الحارس")
    ])
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.samrahPanel)
    .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    PlayersGrid(players: [
        PlayerCardItem(name: "فيصل", avatar: "avatar1", subtitle: "المضيف"),
        PlayerCardItem(name: "نورة", avatar: "avatar2"),
        PlayerCardItem(name: "سارة", avatar: "avatar2", subtitle: "الحارس")
    ])
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.samrahPanel)
    .environment(\.layoutDirection, .rightToLeft)
    .dynamicTypeSize(.accessibility3)
}
