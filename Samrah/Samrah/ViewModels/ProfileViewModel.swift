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

    // Goes back to what was saved
    func cancelChanges() {
        draft = profile
    }
}
