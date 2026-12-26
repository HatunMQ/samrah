import UIKit
import Combine

@MainActor
final class ProximityService: ObservableObject {

    @Published private(set) var isNear = false

    @Published private(set) var isAvailable = false

    private var observer: AnyCancellable?

    // MARK: - Start Monitoring

    func startMonitoring() {

        stopMonitoring()

        UIDevice.current.isProximityMonitoringEnabled = true

        isAvailable =
            UIDevice.current.isProximityMonitoringEnabled

        guard isAvailable else {
            return
        }

        isNear = UIDevice.current.proximityState

        observer = NotificationCenter.default
            .publisher(
                for: UIDevice.proximityStateDidChangeNotification
            )
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in

                Task { @MainActor in

                    self?.isNear =
                        UIDevice.current.proximityState
                }
            }
    }

    // MARK: - Stop Monitoring

    func stopMonitoring() {

        observer?.cancel()

        observer = nil

        UIDevice.current.isProximityMonitoringEnabled = false

        isNear = false

        isAvailable = false
    }
}
