import SwiftUI
import Combine
import UIKit

@MainActor
final class HowToPlayViewModel: ObservableObject {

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

    @Published private(set) var currentStep: HowToPlayStep

    @Published private(set) var audioState: AudioTestState = .idle

    @Published var shouldDismiss = false

    @Published var showAudioAlert = false

    // MARK: - Services

    private let audioService = AudioService()

    private let proximityService = ProximityService()

    private let hapticService = HapticService.shared

    private var proximityObserver: AnyCancellable?

    private var backgroundObserver: AnyCancellable?

    private var waitingForReceiver = false

    // MARK: - Initialization

    init(
        initialStep: HowToPlayStep = .introduction
    ) {

        currentStep = initialStep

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

            currentStep = .winning

        case .winning:

            closeGuide()

        case .privacy:

            currentStep = .privacyTest

            startAudioTest()

        case .privacyTest:

            guard canConfirmAudio else {
                return
            }

            hapticService.success()

            stopAudio()

            currentStep = .introduction
        }
    }

    // MARK: - Secondary Action

    func secondaryAction() {

        switch currentStep {

        case .introduction:

            currentStep = .privacy

        case .roles:

            currentStep = .introduction

        case .round:

            currentStep = .roles

        case .winning:

            currentStep = .round

        case .privacy:

            currentStep = .introduction

        case .privacyTest:

            startAudioTest()
        }
    }

    // MARK: - Start Audio Test

    func startAudioTest() {

        stopAudio()

        audioState = .idle

        hapticService.privateMessage()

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

        proximityService.startMonitoring()

        guard proximityService.isAvailable else {

            audioState = .unavailable

            showAudioAlert = true

            stopAudio()

            return
        }

        proximityObserver = proximityService.$isNear
            .removeDuplicates()
            .sink { [weak self] isNear in

                Task { @MainActor in

                    self?.handleProximityChange(isNear)
                }
            }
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

            if audioState == .waiting &&
                UIDevice.current.proximityState {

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
            isNear: UIDevice.current.proximityState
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

        proximityObserver?.cancel()

        proximityObserver = nil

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

        case .winning:

            currentStep = .round

        case .privacy:

            currentStep = .introduction

        case .privacyTest:

            currentStep = .privacy
        }
    }

    // MARK: - Close Guide

    func closeGuide() {

        stopAudio()

        shouldDismiss = true
    }
}
