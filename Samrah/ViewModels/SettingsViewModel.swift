import SwiftUI
import AVFoundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {

    // MARK: - Settings

    @Published var narratorEnabled: Bool

    @Published var soundEffectsEnabled: Bool

    @Published var vibrationEnabled: Bool

    @Published var showAudioAlert = false

    // MARK: - Storage

    private let defaults: UserDefaults

    private let synthesizer = AVSpeechSynthesizer()

    // MARK: - Keys

    private enum Keys {

        static let narrator = "narratorEnabled"

        static let effects = "soundEffectsEnabled"

        static let vibration = "vibrationEnabled"
    }

    // MARK: - Initialization

    init(defaults: UserDefaults = .standard) {

        self.defaults = defaults

        narratorEnabled =
            defaults.object(forKey: Keys.narrator)
            as? Bool ?? true

        soundEffectsEnabled =
            defaults.object(forKey: Keys.effects)
            as? Bool ?? true

        vibrationEnabled =
            defaults.object(forKey: Keys.vibration)
            as? Bool ?? true
    }

    // MARK: - Save Settings

    func saveSettings() {

        defaults.set(
            narratorEnabled,
            forKey: Keys.narrator
        )

        defaults.set(
            soundEffectsEnabled,
            forKey: Keys.effects
        )

        defaults.set(
            vibrationEnabled,
            forKey: Keys.vibration
        )
    }

    // MARK: - Audio Test

    func testPrivateAudio() {

        stopAudio()

        let outputs = AVAudioSession.sharedInstance()
            .currentRoute.outputs

        let supportedOutputs: [AVAudioSession.Port] = [
            .headphones,
            .bluetoothA2DP,
            .bluetoothHFP,
            .bluetoothLE,
            .builtInReceiver
        ]

        guard !outputs.isEmpty,
              outputs.allSatisfy({
                  supportedOutputs.contains($0.portType)
              })
        else {

            showAudioAlert = true
            return
        }

        let speech = AVSpeechUtterance(
            string: "واحد، اثنين، ثلاثة"
        )

        speech.voice = AVSpeechSynthesisVoice(
            language: "ar-SA"
        )

        speech.rate = 0.45

        synthesizer.speak(speech)
    }

    // MARK: - Stop Audio

    func stopAudio() {

        synthesizer.stopSpeaking(at: .immediate)
    }
}
