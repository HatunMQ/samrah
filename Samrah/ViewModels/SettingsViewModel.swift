import AVFoundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {

    // MARK: - Settings

    var narratorEnabled: Bool

    var soundEffectsEnabled: Bool

    var vibrationEnabled: Bool

    var showAudioAlert = false

    // MARK: - Storage

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()

    // MARK: - Initialization

    init() {

        let store = SettingsStore()

        narratorEnabled = store.isOn(.narrator)

        soundEffectsEnabled = store.isOn(.soundEffects)

        vibrationEnabled = store.isOn(.vibration)
    }

    // MARK: - Save Settings

    func saveSettings() {

        let store = SettingsStore()

        store.save(narratorEnabled, for: .narrator)

        store.save(soundEffectsEnabled, for: .soundEffects)

        store.save(vibrationEnabled, for: .vibration)
    }

    // MARK: - Audio Test

    func testPrivateAudio() {

        stopAudio()

        useEarpiece()

        let supportedOutputs: [AVAudioSession.Port] = [
            .headphones,
            .bluetoothA2DP,
            .bluetoothHFP,
            .bluetoothLE,
            .builtInReceiver
        ]

        let outputs = AVAudioSession.sharedInstance()
            .currentRoute.outputs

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

    // MARK: - NEW: Earpiece (added while merging)
    // TODO: Test on a real iPhone, with and without headphones

    // Moves the sound from the loudspeaker to the earpiece or headphones
    private func useEarpiece() {

        let session = AVAudioSession.sharedInstance()

        try? session.setCategory(
            .playAndRecord,
            mode: .default,
            options: [.allowBluetoothA2DP]
        )

        try? session.setActive(true)
    }

    // MARK: - Stop Audio

    func stopAudio() {

        synthesizer.stopSpeaking(at: .immediate)
    }
}
