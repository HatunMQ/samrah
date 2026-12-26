import Foundation

struct ProfileStore {
    let defaults: UserDefaults

    func load() -> Player {
        defaults.data(forKey: "player").flatMap {
            try? JSONDecoder().decode(Player.self, from: $0)
        } ?? Player()
    }

    func save(_ player: Player) {
        if let data = try? JSONEncoder().encode(player) {
            defaults.set(data, forKey: "player")
        }
    }

    func clear() { defaults.removeObject(forKey: "player") }
}
