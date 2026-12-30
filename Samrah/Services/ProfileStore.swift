import Foundation

// Saves the player's name and picture on this phone
struct ProfileStore {
    private let defaults = UserDefaults.standard
    private let key = "player"

    // Returns an empty profile if nothing is saved yet
    func load() -> PlayerProfile {
        guard let data = defaults.data(forKey: key),
              let profile = try? JSONDecoder().decode(PlayerProfile.self, from: data) else {
            return PlayerProfile()
        }
        return profile
    }

    func save(_ profile: PlayerProfile) {
        if let data = try? JSONEncoder().encode(profile) {
            defaults.set(data, forKey: key)
        }
    }
}
