/// What the app knows about the vehicle's motion.
///
/// Version 1 always reports `.unknown`. A later version can feed this from
/// Core Motion (`CMMotionActivity.automotive`) without touching the policy.
public enum DrivingState: String, Hashable, Sendable {
    case unknown
    case parked
    case driving
}

/// The decision taken before opening a service.
public enum LaunchDecision: Hashable, Sendable {
    case proceed
    /// Ask the user to confirm the vehicle is parked.
    case confirmParked
    /// Never open video while driving. This cannot be turned off in settings.
    case blockedWhileDriving
}

public enum SafetyPolicy {
    public static func decision(
        for service: MediaService,
        drivingState: DrivingState,
        confirmBeforeParkedOnly: Bool
    ) -> LaunchDecision {
        guard service.drivingUsage == .parkedOnly else { return .proceed }
        switch drivingState {
        case .driving:
            return .blockedWhileDriving
        case .parked:
            return .proceed
        case .unknown:
            return confirmBeforeParkedOnly ? .confirmParked : .proceed
        }
    }
}
