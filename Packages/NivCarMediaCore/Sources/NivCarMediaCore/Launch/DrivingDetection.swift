import Foundation

/// Reports the vehicle's motion from the platform layer (Core Motion on iOS).
///
/// The app owns one long-lived monitor in its composition root and the view
/// model starts and stops it with the app's foreground state.
@MainActor
public protocol DrivingStateMonitoring: AnyObject {
    /// Starts reporting. Implementations may call `onChange` immediately with
    /// the current state (for example a driving state that is still held).
    func start(onChange: @escaping @MainActor (DrivingState) -> Void)
    /// Stops sensor updates. An implementation may still report once more,
    /// for example when a held driving state lapses.
    func stop()
}

/// Never reports anything, so the state stays `.unknown` and video always
/// needs an explicit parked confirmation. Used when no sensor is available.
@MainActor
public final class NoDrivingMonitor: DrivingStateMonitoring {
    public init() {}
    public func start(onChange: @escaping @MainActor (DrivingState) -> Void) {}
    public func stop() {}
}

/// Always reports the same state. For UI tests (`-uiTestingDriving`) and previews.
@MainActor
public final class FixedDrivingMonitor: DrivingStateMonitoring {
    public let state: DrivingState

    public init(_ state: DrivingState) {
        self.state = state
    }

    public func start(onChange: @escaping @MainActor (DrivingState) -> Void) {
        onChange(state)
    }

    public func stop() {}
}

/// One motion-activity update, free of Core Motion types so the rules are testable anywhere.
public struct MotionReading: Hashable, Sendable {
    public enum Confidence: Hashable, Sendable {
        case low, medium, high
    }

    public var automotive: Bool
    public var confidence: Confidence

    public init(automotive: Bool, confidence: Confidence) {
        self.automotive = automotive
        self.confidence = confidence
    }
}

/// Turns motion readings into a conservative `DrivingState`.
///
/// - Automotive activity with medium or high confidence is positive evidence: `.driving`.
/// - Low-confidence automotive readings never *start* a driving state, but they keep an
///   existing one alive (they are common while a car slows down or crawls in traffic).
/// - When the evidence stops (another activity, no activity, or monitoring was interrupted
///   because the app left the foreground), `.driving` is **held** for `holdDuration`.
///   A brief non-automotive reading in traffic, or a quick look at Control Center, must not
///   unlock video.
/// - Nothing here ever produces `.parked`: the absence of motion is not proof of parking.
///
/// Times are seconds on a monotonic clock (`ContinuousClock` on iOS), so changing
/// the device time cannot shorten the hold.
///
/// The hold duration is a starting value. It has not been validated in a real vehicle.
public struct DrivingSignalFilter: Hashable, Sendable {
    public static let defaultHoldDuration: TimeInterval = 60

    public let holdDuration: TimeInterval
    private var evidenceIsCurrent = false
    private var evidenceEndedAt: TimeInterval?

    public init(holdDuration: TimeInterval = DrivingSignalFilter.defaultHoldDuration) {
        self.holdDuration = max(0, holdDuration)
    }

    /// Records one update. `nil` means Core Motion delivered no activity.
    public mutating func record(_ reading: MotionReading?, at time: TimeInterval) {
        guard let reading, reading.automotive else {
            endEvidence(at: time)
            return
        }
        if reading.confidence != .low {
            evidenceIsCurrent = true
            evidenceEndedAt = nil
        }
        // Low-confidence automotive: keep whatever state we had.
    }

    /// Monitoring stopped or the sensor is unavailable: evidence can no longer be refreshed.
    public mutating func interrupt(at time: TimeInterval) {
        endEvidence(at: time)
    }

    public func state(at time: TimeInterval) -> DrivingState {
        if evidenceIsCurrent { return .driving }
        guard let ended = evidenceEndedAt else { return .unknown }
        // A time earlier than the end (should not happen with a monotonic clock)
        // is treated as "still within the hold", which is the safe side.
        return time < ended + holdDuration ? .driving : .unknown
    }

    /// When a held `.driving` state lapses, or `nil` when nothing is pending at `time`.
    public func holdExpiry(after time: TimeInterval) -> TimeInterval? {
        guard !evidenceIsCurrent, let ended = evidenceEndedAt else { return nil }
        let expiry = ended + holdDuration
        return expiry > time ? expiry : nil
    }

    private mutating func endEvidence(at time: TimeInterval) {
        guard evidenceIsCurrent else { return }
        evidenceIsCurrent = false
        evidenceEndedAt = time
    }
}
