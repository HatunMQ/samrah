import Foundation

// Saves the sound and vibration settings on this phone
struct SettingsStore {
    enum Setting: String {
        case narrator = "narratorEnabled"
        case soundEffects = "soundEffectsEnabled"
        case vibration = "vibrationEnabled"
    }

    private let defaults = UserDefaults.standard

    // Every setting is on until the player turns it off
    func isOn(_ setting: Setting) -> Bool {
        defaults.object(forKey: setting.rawValue) as? Bool ?? true
    }

    func save(_ isOn: Bool, for setting: Setting) {
        defaults.set(isOn, forKey: setting.rawValue)
    }
}
