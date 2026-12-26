import Foundation
import AVFoundation
import Combine

@MainActor
final class AudioService: NSObject, ObservableObject {

    // MARK: - Properties

    private let session = AVAudioSession.sharedInstance()

    private let synthesizer = AVSpeechSynthesizer()

    private var routeObserver: AnyCancellable?

    private var interruptionObserver: AnyCancellable?

    private var activeUtterance: AVSpeechUtterance?

    private var activeRouteID: String?

    var onPlaybackFinished: (() -> Void)?

    var onPlaybackInterrupted: (() -> Void)?

    // MARK: - Initialization

    override init() {

        super.init()

        synthesizer.delegate = self

        synthesizer.usesApplicationAudioSession = true
    }

    // MARK: - Audio Output

    enum Output {

        case receiver

        case headphones

        case unsupported
    }

    var currentOutput: Output {

        let outputs = session.currentRoute.outputs

        guard outputs.count == 1,
              let output = outputs.first else {

            return .unsupported
        }

        switch output.portType {

        case .builtInReceiver:

            return .receiver

        case .headphones,
             .bluetoothA2DP,
             .bluetoothHFP,
             .bluetoothLE:

            return .headphones

        default:

            return .unsupported
        }
    }

    // MARK: - Configure Audio Session

    func prepareSession() throws {

        try session.setCategory(
            .playAndRecord,
            mode: .default,
            options: [.allowBluetoothA2DP]
        )

        try session.setActive(true)

        startObserving()
    }

    // MARK: - Play Test Message

    @discardableResult
    func playTestMessage(
        isNear: Bool
    ) -> Bool {

        stopPlayback()

        switch currentOutput {

        case .receiver:

            guard isNear else {
                return false
            }

        case .headphones:

            break

        case .unsupported:

            return false
        }

        guard let output = session.currentRoute.outputs.first
        else {
            return false
        }

        let speech = AVSpeechUtterance(
            string: "حيّاك في سمرة"
        )

        speech.voice = AVSpeechSynthesisVoice(
            language: "ar-SA"
        )

        speech.rate = 0.45

        activeRouteID = output.uid

        activeUtterance = speech

        synthesizer.speak(speech)

        return true
    }

    // MARK: - Stop Playback

    func stopPlayback() {

        activeUtterance = nil

        activeRouteID = nil

        synthesizer.stopSpeaking(at: .immediate)
    }

    // MARK: - Monitor Audio Changes

    private func startObserving() {

        routeObserver = NotificationCenter.default
            .publisher(
                for: AVAudioSession.routeChangeNotification
            )
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in

                Task { @MainActor in

                    self?.handleRouteChange()
                }
            }

        interruptionObserver = NotificationCenter.default
            .publisher(
                for: AVAudioSession.interruptionNotification
            )
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in

                Task { @MainActor in

                    self?.stopPlayback()

                    self?.onPlaybackInterrupted?()
                }
            }
    }

    // MARK: - Handle Route Change

    private func handleRouteChange() {

        guard let activeRouteID else {
            return
        }

        let outputs = session.currentRoute.outputs

        guard outputs.count == 1,
              outputs.first?.uid == activeRouteID,
              currentOutput != .unsupported else {

            stopPlayback()

            onPlaybackInterrupted?()

            return
        }
    }

    // MARK: - End Session

    func endSession() {

        stopPlayback()

        routeObserver?.cancel()

        interruptionObserver?.cancel()

        routeObserver = nil

        interruptionObserver = nil

        try? session.setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
    }
}

// MARK: - Speech Delegate

extension AudioService: AVSpeechSynthesizerDelegate {

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {

        let identifier = ObjectIdentifier(utterance)

        Task { @MainActor [weak self] in

            guard let self,
                  let active = self.activeUtterance,
                  ObjectIdentifier(active) == identifier
            else {
                return
            }

            self.activeUtterance = nil

            self.activeRouteID = nil

            self.onPlaybackFinished?()
        }
    }
}
