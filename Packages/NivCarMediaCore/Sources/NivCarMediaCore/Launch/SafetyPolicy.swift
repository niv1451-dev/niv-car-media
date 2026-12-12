/// What the app knows about the vehicle's motion.
///
/// Core Motion may provide a one-way positive driving signal in the app layer.
/// No absence-of-motion signal is sufficient to infer `.parked`.
public enum DrivingState: String, Hashable, Sendable {
    case unknown
    case parked
    case driving
}

/// What the user said about who is using the phone during the current drive.
///
/// A statement, never proof: iOS cannot tell a driver from a passenger, and
/// the app cannot know whether the screen is visible from the driver's seat.
/// It is kept in memory only, for one drive, and never saved.
public enum OccupantDeclaration: String, Hashable, Sendable {
    /// Not asked yet during this drive.
    case unanswered
    case driver
    case passenger
}

/// The decision taken before opening a service.
/// Video is never opened from an unknown motion state without explicit confirmation.
public enum LaunchDecision: Hashable, Sendable {
    case proceed
    /// Ask the user to confirm the vehicle is parked.
    case confirmParked
    /// Ask "are you the driver?" first. Only while driving, only for video,
    /// only when the question is enabled and not answered during this drive.
    case askIfDriver
    /// Video while driving, for the driver (or anyone who has not said they
    /// are a passenger). No setting turns this off for the driver.
    case blockedWhileDriving
}

public enum SafetyPolicy {
    /// Whether a declared passenger may open video while the vehicle is moving.
    ///
    /// On, by the owner's product decision of 2026-12-12, made after the legal
    /// review in docs/LEGAL_REVIEW_PASSENGER_MODE.md: "I am the passenger"
    /// opens all six services during the current drive. It affects the iPhone
    /// screen only; iOS and the car keep blocking video on the CarPlay screen.
    /// The driver branch below never reads it: the driver, an unanswered
    /// question and a turned-off question always block video while driving.
    /// A core test and scripts/verify-project.ps1 check that driver branch.
    public static let passengerVideoWhileDrivingEnabled = true

    /// The decision with the driver question off: identical to version 0.1.x.
    public static func decision(
        for service: MediaService,
        drivingState: DrivingState
    ) -> LaunchDecision {
        decision(for: service, drivingState: drivingState, occupant: .unanswered, asksIfDriver: false)
    }

    /// The decision the app uses. The passenger branch always reads the
    /// shipped constant above; nothing in the app can pass another value.
    public static func decision(
        for service: MediaService,
        drivingState: DrivingState,
        occupant: OccupantDeclaration,
        asksIfDriver: Bool
    ) -> LaunchDecision {
        decision(
            for: service, drivingState: drivingState, occupant: occupant,
            asksIfDriver: asksIfDriver, passengerVideoEnabled: passengerVideoWhileDrivingEnabled
        )
    }

    /// Internal so the tests can check the passenger branch both ways.
    static func decision(
        for service: MediaService,
        drivingState: DrivingState,
        occupant: OccupantDeclaration,
        asksIfDriver: Bool,
        passengerVideoEnabled: Bool
    ) -> LaunchDecision {
        guard service.drivingUsage == .parkedOnly else { return .proceed }
        switch drivingState {
        case .driving:
            // With the question off the user is always treated as the driver,
            // whatever was answered before.
            guard asksIfDriver else { return .blockedWhileDriving }
            switch occupant {
            case .unanswered:
                return .askIfDriver
            case .driver:
                return .blockedWhileDriving
            case .passenger:
                return passengerVideoEnabled ? .proceed : .blockedWhileDriving
            }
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
