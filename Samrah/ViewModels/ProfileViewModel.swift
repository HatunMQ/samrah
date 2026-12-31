import Foundation
import Observation

@MainActor
@Observable
final class ProfileViewModel {
    // What is saved on the phone
    private(set) var profile: PlayerProfile
    // What the player is typing now
    var draft: PlayerProfile

    init() {
        let savedProfile = ProfileStore().load()
        profile = savedProfile
        draft = savedProfile
    }

    // False the first time the app opens
    var hasProfile: Bool { !profile.cleanName.isEmpty }

    // The name is required
    var canSave: Bool { !draft.cleanName.isEmpty }

    func save() {
        guard canSave else { return }
        draft.name = draft.cleanName
        profile = draft
        ProfileStore().save(profile)
    }

    // MARK: - Settings page

    /// Saves the new name. An empty name goes back to the old one.
    /// Returns true only if the name really changed.
    func saveName() -> Bool {
        guard canSave, draft.cleanName != profile.name else {
            draft.name = profile.name
            return false
        }
        save()
        return true
    }

    /// Saves the character right away, without touching a name that is still being typed
    func saveAvatar(_ avatar: PlayerProfile.Avatar) {
        draft.avatar = avatar
        profile.avatar = avatar
        ProfileStore().save(profile)
    }
}
