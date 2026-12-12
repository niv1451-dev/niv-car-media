import CoreMotion
import Foundation
import NivCarMediaCore

/// Core Motion adapter. It only converts `CMMotionActivity` updates into
/// `MotionReading` values. The rules (confidence threshold, the hold after the
/// evidence stops, never inferring "parked") live in `DrivingSignalFilter` in
/// the core package, where they are unit-tested.
///
/// The composition root owns one instance for the whole app lifetime, so a
/// held driving state survives a short trip out of the foreground.
///
/// Limits: Core Motion classifies activity heuristically. It can report
/// "automotive" while the car is parked with the engine running, or miss a
/// short drive. This must be validated in the real vehicle (docs/DEVICE_TEST_PLAN.md).
@MainActor
final class MotionDrivingMonitor: DrivingStateMonitoring {
    private let manager = CMMotionActivityManager()
    private var filter = DrivingSignalFilter()
    private var onChange: (@MainActor (DrivingState) -> Void)?
    private var isReceivingUpdates = false
    private var expiryTask: Task<Void, Never>?
    private let clockOrigin = ContinuousClock.now

    /// Seconds on `ContinuousClock`: it never goes backwards when the user changes
    /// the time, and it keeps counting while the device sleeps, the same clock
    /// `Task.sleep` uses for the expiry below.
    private var now: TimeInterval {
        let elapsed = (ContinuousClock.now - clockOrigin).components
        return TimeInterval(elapsed.seconds) + TimeInterval(elapsed.attoseconds) / 1e18
    }

    func start(onChange: @escaping @MainActor (DrivingState) -> Void) {
        self.onChange = onChange
        publish() // A driving state may still be held from before the app left the foreground.

        // Denied or restricted permission: Core Motion delivers nothing, so the
        // state stays unknown and video keeps asking for a parked confirmation.
        guard !isReceivingUpdates, CMMotionActivityManager.isActivityAvailable() else { return }
        isReceivingUpdates = true
        manager.startActivityUpdates(to: .main) { activity in
            // Convert to a value type before hopping to the main actor.
            let reading = activity.map {
                MotionReading(automotive: $0.automotive, confidence: MotionReading.Confidence($0.confidence))
            }
            Task { @MainActor in
                self.receive(reading)
            }
        }
    }

    func stop() {
        if isReceivingUpdates {
            manager.stopActivityUpdates()
            isReceivingUpdates = false
        }
        filter.interrupt(at: now)
        publish()
    }

    private func receive(_ reading: MotionReading?) {
        // An update already queued when stop() ran must not revive the evidence:
        // with no end time it would never expire.
        guard isReceivingUpdates else { return }
        filter.record(reading, at: now)
        publish()
    }

    /// Reports the current state and, while a driving state is held, schedules
    /// one more report for the moment the hold lapses.
    private func publish() {
        let time = now
        onChange?(filter.state(at: time))

        expiryTask?.cancel()
        expiryTask = nil
        guard let expiry = filter.holdExpiry(after: time) else { return }
        expiryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(expiry - time))
            guard !Task.isCancelled else { return }
            self?.publish()
        }
    }

    /// Shown in Settings so the user knows whether automatic detection can work at all.
    static var permissionSummary: String {
        guard CMMotionActivityManager.isActivityAvailable() else {
            return "לא זמין במכשיר הזה"
        }
        switch CMMotionActivityManager.authorizationStatus() {
        case .authorized: return "מאושרת"
        case .notDetermined: return "טרם אושרה"
        case .denied: return "חסומה – זיהוי נסיעה כבוי"
        case .restricted: return "מוגבלת – זיהוי נסיעה כבוי"
        @unknown default: return "לא ידוע"
        }
    }
}

private extension MotionReading.Confidence {
    init(_ confidence: CMMotionActivityConfidence) {
        switch confidence {
        case .high: self = .high
        case .medium: self = .medium
        default: self = .low // .low, and any value a future SDK adds
        }
    }
}
