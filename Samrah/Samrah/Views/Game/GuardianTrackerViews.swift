import SwiftUI

// The guardian's and tracker's screens: choose a player, then see the result

// MARK: - Guardian: choose

struct GuardianChooseView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    private var hint: String {
        var text = "تقدر تحمي نفسك."
        if let lastProtected = store.lastProtected {
            text += " ما تقدر تختار \(lastProtected.name) ليلتين ورا بعض."
        }
        return text
    }

    var body: some View {
        PickPlayerView(
            title: "مين تبي تحمي؟",
            message: hint,
            artName: "role_guard_shield",
            fallbackSymbol: "shield.lefthalf.filled",
            players: store.allPlayers,
            blockedPlayer: store.lastProtected,
            buttonTitle: "تأكيد الحماية",
            onConfirm: { store.confirmProtection() },
            onLeave: onLeave
        )
    }
}

// MARK: - Guardian: done

struct GuardianDoneView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        CardScreen(
            artName: "role_guard_shield",
            fallbackSymbol: "shield.lefthalf.filled",
            buttonTitle: "إخفاء الاختيار",
            onButton: { store.hideProtection() },
            onLeave: onLeave
        ) {
            ScreenTitle(text: "تمت الحماية")
            ScreenBody(text: "اختيارك: \(store.myChoice?.name ?? "")")
        }
    }
}

// MARK: - Tracker: choose

struct TrackerChooseView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        PickPlayerView(
            title: "مين تبي تفحص؟",
            message: "اختر لاعب، بنقول لك فريقه بس",
            artName: "role_tracker_lens",
            fallbackSymbol: "magnifyingglass",
            players: store.choosablePlayers,
            buttonTitle: "تأكيد الفحص",
            onConfirm: { store.confirmInspection() },
            onLeave: onLeave
        )
    }
}

// MARK: - Tracker: result

struct TrackerResultView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        CardScreen(
            artName: "role_tracker_lens",
            fallbackSymbol: "magnifyingglass",
            buttonTitle: "إخفاء النتيجة",
            onButton: { store.hideInspection() },
            onLeave: onLeave
        ) {
            ScreenTitle(text: "نتيجة الفحص")
            ScreenBody(text: "\(store.myChoice?.name ?? "") من \(store.inspectedIsGang ? "العصابة" : "أهل الحارة")")
        }
    }
}

// MARK: - End of the night

// Temporary: replaced by Raneem's morning screen
struct NightOverView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            round: store.round,
            onLeave: onLeave
        ) {
            ScreenTitle(text: "انتهى الليل")
            ScreenBody(text: store.victim.map { "العصابة وصلت لـ \($0.name)" } ?? "ما أحد تضرر الليلة")
        } buttons: {
            EmptyView()
        }
    }
}

// MARK: - Shared choose screen

struct PickPlayerView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    let title: String
    let message: String
    let artName: String
    let fallbackSymbol: String
    let players: [Player]
    var blockedPlayer: Player? = nil
    let buttonTitle: String
    let onConfirm: () -> Void
    let onLeave: () -> Void

    // Two columns, or one when the user's text size is very large
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12),
              count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        GamePanelScreen(
            artName: artName,
            fallbackSymbol: fallbackSymbol,
            timer: (store.timerText, store.secondsLeft),
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            ScreenBody(text: message)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(players) { player in
                    PlayerTile(
                        player: player,
                        isSelected: store.myChoice == player,
                        chosenBy: [],
                        note: note(for: player)
                    ) {
                        store.select(player)
                    }
                    .disabled(player == blockedPlayer)
                    .opacity(player == blockedPlayer ? 0.6 : 1)
                }
            }
            .padding(.top, 4)
        } buttons: {
            GameButton(title: buttonTitle, isEnabled: store.myChoice != nil, action: onConfirm)
        }
    }

    private func note(for player: Player) -> String? {
        if player == blockedPlayer { return "محمي الليلة الماضية" }
        return player == store.me ? "أنت" : nil
    }
}
