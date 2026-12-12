import CoreMotion
import Foundation
import NivCarMediaCore

/// Reports positive evidence of automotive movement only.
/// Stationary, walking, unavailable, and denied-permission states remain unknown;
/// the app must never infer that a vehicle is parked from an absence of motion.
@MainActor
final class MotionDrivingMonitor {
    private let manager = CMMotionActivityManager()
    private var isRunning = false

    func start(onStateChange: @escaping @MainActor @Sendable (DrivingState) -> Void) {
        guard !isRunning else { return }
        guard CMMotionActivityManager.isActivityAvailable() else {
            onStateChange(.unknown)
            return
        }

        isRunning = true
        manager.startActivityUpdates(to: .main) { activity in
            // Extract value types before hopping to the main actor.
            let detectedAutomotiveMotion = activity.map {
                $0.automotive && $0.confidence != .low
            } ?? false
            Task { @MainActor in
                onStateChange(detectedAutomotiveMotion ? .driving : .unknown)
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        manager.stopActivityUpdates()
        isRunning = false
    }
}
