import UIKit

@MainActor
final class HapticService {

    static let shared = HapticService()

    private init() {}

    // MARK: - User Preferences

    private var isEnabled: Bool {

        UserDefaults.standard.object(
            forKey: "vibrationEnabled"
        ) as? Bool ?? true
    }

    // MARK: - Private Message

    func privateMessage() {

        guard isEnabled else { return }

        let generator = UINotificationFeedbackGenerator()

        generator.prepare()

        generator.notificationOccurred(.warning)
    }

    // MARK: - Success

    func success() {

        guard isEnabled else { return }

        let generator = UINotificationFeedbackGenerator()

        generator.notificationOccurred(.success)
    }

    // MARK: - Selection

    func selection() {

        guard isEnabled else { return }

        let generator = UISelectionFeedbackGenerator()

        generator.selectionChanged()
    }

    // MARK: - Error

    func error() {

        guard isEnabled else { return }

        let generator = UINotificationFeedbackGenerator()

        generator.notificationOccurred(.error)
    }
}
