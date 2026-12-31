import Observation

@MainActor
@Observable
final class SettingsViewModel {

    // MARK: - Settings

    // Each switch saves itself as soon as it changes

    var narratorEnabled: Bool {
        didSet { SettingsStore().save(narratorEnabled, for: .narrator) }
    }

    var soundEffectsEnabled: Bool {
        didSet { SettingsStore().save(soundEffectsEnabled, for: .soundEffects) }
    }

    var vibrationEnabled: Bool {
        didSet { SettingsStore().save(vibrationEnabled, for: .vibration) }
    }

    // MARK: - Initialization

    init() {

        let store = SettingsStore()

        narratorEnabled = store.isOn(.narrator)

        soundEffectsEnabled = store.isOn(.soundEffects)

        vibrationEnabled = store.isOn(.vibration)
    }
}
