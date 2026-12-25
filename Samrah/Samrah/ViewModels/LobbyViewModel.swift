import Foundation
import Observation

@MainActor
@Observable
final class LobbyViewModel {
    let isHost: Bool
    let code = "4829"// Temporary
    let minimumPlayers = 4
    private(set) var players: [PlayerCardItem]

    init(isHost: Bool) {
        self.isHost = isHost

        // Temporary
        if isHost {
            players = [
                PlayerCardItem(name: "فيصل", avatar: "avatar1", subtitle: "المضيف")
            ]
        } else {
            players = [
                PlayerCardItem(name: "نورة", avatar: "avatar2", subtitle: "المضيف"),
                PlayerCardItem(name: "فيصل", avatar: "avatar1", subtitle: "أنت")
            ]
        }
    }

    var canStart: Bool {
        isHost && players.count >= minimumPlayers
    }

    var title: String {
        if !isHost { return "حيّاك في الجلسة" }
        return canStart ? "اكتملت اللمّة!" : "جلستك جاهزة"
    }

    // No message once the host can start
    var message: String? {
        // Temporary: use the real host name
        if !isHost { return "ننتظر نورة تبدأ اللعبة" }
        return canStart ? nil : "ننتظر الباقين يدخلون..."
    }

    var shareText: String {
        "ادخل جلستنا في سمرة، الكود: \(code)"
    }

    // Temporary
    func simulatePlayersJoining() async {
        let guests = [
            PlayerCardItem(name: "فهد", avatar: "avatar1"),
            PlayerCardItem(name: "سارة", avatar: "avatar2"),
            PlayerCardItem(name: "بدر", avatar: "avatar1"),
            PlayerCardItem(name: "ريم", avatar: "avatar2")
        ]

        for guest in guests {
            do {
                try await Task.sleep(for: .seconds(1))
            } catch {
                return
            }
            players.append(guest)
        }
    }
}
