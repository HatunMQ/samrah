import SwiftUI
import Combine

@MainActor
final class SamrahViewModel: ObservableObject {

    // MARK: - Screens

    enum Screen {
        case splash
        case welcome
        case setup
        case home
    }

    // MARK: - Presented Screens

    enum Sheet: String, Identifiable {

        case settings

        var id: String {
            rawValue
        }
    }

    // MARK: - Properties

    @Published private(set) var screen = Screen.splash

    @Published var sheet: Sheet?

    @Published var draft = Player()

    @Published private(set) var player: Player

    private let store: ProfileStore

    // MARK: - Initialization

    init(defaults: UserDefaults = .standard) {

        let profileStore = ProfileStore(
            defaults: defaults
        )

        self.store = profileStore
        self.player = profileStore.load()
    }

    // MARK: - Navigation

    func advance() {

        switch screen {

        case .splash:

            #if DEBUG

            // Show onboarding during development
            screen = .welcome

            #else

            // Skip onboarding for returning players
            screen = player.cleanName.isEmpty
                ? .welcome
                : .home

            #endif

        case .welcome:

            screen = .setup

        case .setup:

            save()

        case .home:

            break
        }
    }

    // MARK: - Back Navigation

    func back() {

        screen = .welcome
    }

    // MARK: - Open Settings

    func openSettings() {

        draft = player

        sheet = .settings
    }

    // MARK: - Close Settings

    func closeSettings() {

        draft = player

        sheet = nil
    }

    // MARK: - Save Player

    func save() {

        guard !draft.cleanName.isEmpty else {
            return
        }

        draft.name = draft.cleanName

        player = draft

        store.save(player)

        sheet = nil

        screen = .home
    }

    // MARK: - Delete Player

    func forgetPlayer() {

        store.clear()

        player = Player()

        draft = Player()

        sheet = nil

        screen = .setup
    }
}
