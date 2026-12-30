import UIKit
import Combine

// Tells if the phone is near the player's ear
@MainActor
final class ProximityService {

    private(set) var isAvailable = false

    var onChange: ((Bool) -> Void)?

    private var observer: AnyCancellable?

    var isNear: Bool {
        UIDevice.current.proximityState
    }

    // MARK: - Start Monitoring

    func startMonitoring() {

        stopMonitoring()

        UIDevice.current.isProximityMonitoringEnabled = true

        // Stays false on devices without the sensor, like the Simulator
        isAvailable =
            UIDevice.current.isProximityMonitoringEnabled

        guard isAvailable else {
            return
        }

        observer = NotificationCenter.default
            .publisher(
                for: UIDevice.proximityStateDidChangeNotification
            )
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in

                Task { @MainActor in

                    guard let self else { return }

                    self.onChange?(self.isNear)
                }
            }
    }

    // MARK: - Stop Monitoring

    func stopMonitoring() {

        observer?.cancel()

        observer = nil

        UIDevice.current.isProximityMonitoringEnabled = false

        isAvailable = false
    }
}
