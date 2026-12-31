import UIKit
import Combine
import Observation

@MainActor
@Observable
final class HowToPlayViewModel {

    // MARK: - Audio Test State

    enum AudioTestState {

        case idle
        case waiting
        case playing
        case completed
        case interrupted
        case unavailable
    }

    // MARK: - Properties

    private(set) var currentStep: HowToPlayStep = .introduction

    private(set) var audioState: AudioTestState = .idle

    var shouldDismiss = false

    var showAudioAlert = false

    // MARK: - Services

    private let audioService = AudioService()

    private let proximityService = ProximityService()

    @ObservationIgnored private var backgroundObserver: AnyCancellable?

    @ObservationIgnored private var waitingForReceiver = false

    // MARK: - Initialization

    init() {

        setupAudioCallbacks()

        observeBackground()
    }

    // MARK: - Audio Status

    var audioStatusText: String {

        switch audioState {

        case .idle:

            return "اضغط أعد الاختبار للبدء."

        case .waiting:

            return "ارفع جوالك لأذنك"

        case .playing:

            return "جاري تشغيل الصوت..."

        case .completed:

            return "سمعت الصوت لحالك؟"

        case .interrupted:

            return "توقف الصوت، أعد الاختبار."

        case .unavailable:

            return "وصّل سماعاتك وجرّب مرة ثانية."
        }
    }

    var canConfirmAudio: Bool {

        audioState == .completed
    }

    // MARK: - Primary Action

    func primaryAction() {

        switch currentStep {

        case .introduction:

            currentStep = .roles

        case .roles:

            currentStep = .round

        case .round:

            currentStep = .phone

        case .phone:

            currentStep = .privacy

        case .privacy:

            currentStep = .privacyTest

            startAudioTest()

        case .privacyTest:

            guard canConfirmAudio else {
                return
            }

            Haptics.success()

            stopAudio()

            currentStep = .winning

        case .winning:

            closeGuide()
        }
    }

    // MARK: - Secondary Action

    func secondaryAction() {

        switch currentStep {

        case .privacyTest:

            startAudioTest()

        default:

            break
        }
    }

    // MARK: - Start Audio Test

    func startAudioTest() {

        stopAudio()

        audioState = .idle

        Haptics.privateMessage()

        do {

            try audioService.prepareSession()

        } catch {

            audioState = .unavailable

            showAudioAlert = true

            audioService.endSession()

            return
        }

        switch audioService.currentOutput {

        case .headphones:

            playAudio()

        case .receiver:

            waitForEar()

        case .unsupported:

            audioState = .unavailable

            showAudioAlert = true

            audioService.endSession()
        }
    }

    // MARK: - Wait For Ear

    private func waitForEar() {

        audioState = .waiting

        waitingForReceiver = true

        proximityService.onChange = { [weak self] isNear in

            self?.handleProximityChange(isNear)
        }

        proximityService.startMonitoring()

        guard proximityService.isAvailable else {

            audioState = .unavailable

            showAudioAlert = true

            stopAudio()

            return
        }

        // The phone may already be at the ear
        handleProximityChange(proximityService.isNear)
    }

    // MARK: - Proximity Changes

    private func handleProximityChange(
        _ isNear: Bool
    ) {

        guard waitingForReceiver,
              currentStep == .privacyTest else {
            return
        }

        if isNear {

            if audioState == .waiting {

                playAudio()
            }

        } else {

            if audioState == .playing {

                stopAudio()

                audioState = .interrupted
            }
        }
    }

    // MARK: - Play Audio

    private func playAudio() {

        let started = audioService.playTestMessage(
            isNear: proximityService.isNear
        )

        if started {

            audioState = .playing

        } else {

            stopAudio()

            audioState = .unavailable

            showAudioAlert = true
        }
    }

    // MARK: - Audio Callbacks

    private func setupAudioCallbacks() {

        audioService.onPlaybackFinished = { [weak self] in

            guard let self,
                  self.currentStep == .privacyTest,
                  self.audioState == .playing
            else {
                return
            }

            self.stopAudio()

            self.audioState = .completed
        }

        audioService.onPlaybackInterrupted = { [weak self] in

            guard let self,
                  self.currentStep == .privacyTest
            else {
                return
            }

            self.stopAudio()

            self.audioState = .interrupted
        }
    }

    // MARK: - Background

    private func observeBackground() {

        backgroundObserver = NotificationCenter.default
            .publisher(
                for: UIApplication.didEnterBackgroundNotification
            )
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in

                Task { @MainActor in

                    guard let self,
                          self.currentStep == .privacyTest
                    else {
                        return
                    }

                    self.stopAudio()

                    self.audioState = .interrupted
                }
            }
    }

    // MARK: - Stop Audio

    func stopAudio() {

        waitingForReceiver = false

        proximityService.stopMonitoring()

        audioService.endSession()
    }

    // MARK: - Back Navigation

    func goBack() {

        stopAudio()

        switch currentStep {

        case .introduction:

            closeGuide()

        case .roles:

            currentStep = .introduction

        case .round:

            currentStep = .roles

        case .phone:

            currentStep = .round

        case .privacy:

            currentStep = .phone

        case .privacyTest:

            currentStep = .privacy

        case .winning:

            currentStep = .privacy
        }
    }

    // MARK: - Close Guide

    func closeGuide() {

        stopAudio()

        shouldDismiss = true
    }
}
