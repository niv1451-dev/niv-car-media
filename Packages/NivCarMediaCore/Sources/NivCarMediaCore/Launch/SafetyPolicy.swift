/// What the app knows about the vehicle's motion.
///
/// Core Motion may provide a one-way positive driving signal in the app layer.
/// No absence-of-motion signal is sufficient to infer `.parked`.
public enum DrivingState: String, Hashable, Sendable {
    case unknown
    case parked
    case driving
}

/// The decision taken before opening a service.
/// Video is never opened from an unknown motion state without explicit confirmation.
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
        drivingState: DrivingState
    ) -> LaunchDecision {
        guard service.drivingUsage == .parkedOnly else { return .proceed }
        switch drivingState {
        case .driving:
            return .blockedWhileDriving
        case .parked:
            return .proceed
        case .unknown:
            // Unknown is not proof that the vehicle is parked. Video must always
            // require an explicit parked confirmation because the motion sensor
            // cannot prove that the vehicle is safely parked.
            return .confirmParked
        }
    }
}
