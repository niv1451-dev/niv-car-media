import NivCarMediaCore
import SwiftUI

/// Everything a home layout needs. Layouts only draw: every tap on a service
/// goes through `select(_:)`, that is through `HomeViewModel.select`, where the
/// one shared safety decision is made. scripts/verify-project.ps1 checks that
/// layout files never open URLs or answer safety questions themselves.
@MainActor
struct HomeLayoutContext {
    let model: HomeViewModel
    let openSettings: () -> Void
    let openArrange: () -> Void

    var isDriving: Bool { model.drivingState == .driving }

    var status: DriveStatus {
        if model.isPassengerMode { return .passenger }
        switch model.drivingState {
        case .driving: return .driving
        case .parked: return .parked
        case .unknown: return .unknown
        }
    }

    /// Visible services that stay available while driving (navigation), in the user's order.
    var navigationServices: [MediaService] {
        model.visibleServices.filter { $0.drivingUsage == .allowedWhileDriving }
    }

    /// Visible services that open only when parked (video), in the user's order.
    var watchServices: [MediaService] {
        model.visibleServices.filter { $0.drivingUsage == .parkedOnly }
    }

    /// Video while driving: drawn dimmed with a lock. Still tappable, so the
    /// user gets the safety screen that explains why it does not open.
    func isLocked(_ service: MediaService) -> Bool {
        isDriving && service.drivingUsage == .parkedOnly
    }

    func isFavorite(_ service: MediaService) -> Bool {
        model.isFavorite(service.id)
    }

    func select(_ service: MediaService) {
        Task { await model.select(service) }
    }

    func setFilter(_ filter: HomeFilter) {
        model.filter = filter
    }
}

/// What the home screen tells the user about the vehicle.
enum DriveStatus: Hashable {
    case unknown
    case parked
    case driving
    case passenger

    var isMoving: Bool { self == .driving || self == .passenger }

    var title: String {
        switch self {
        case .unknown: "וידאו באישור חניה"
        case .parked: "חונה"
        case .driving: "בנסיעה · וידאו נעול"
        case .passenger: "מצב נוסע · וידאו נעול"
        }
    }

    var shortTitle: String {
        switch self {
        case .unknown: "באישור חניה"
        case .parked: "חונה"
        case .driving: "בנסיעה"
        case .passenger: "מצב נוסע"
        }
    }

    /// Short Latin label for the sport design's gauge.
    var code: String {
        switch self {
        case .unknown: "READY"
        case .parked: "PARK"
        case .driving: "DRIVE"
        case .passenger: "PASSENGER"
        }
    }

    var symbol: String {
        switch self {
        case .unknown: "shield.lefthalf.filled"
        case .parked: "parkingsign"
        case .driving: "car.fill"
        case .passenger: "person.fill"
        }
    }
}
