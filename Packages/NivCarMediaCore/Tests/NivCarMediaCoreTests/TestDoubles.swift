import Foundation
@testable import NivCarMediaCore

/// Records every URL it is asked to open and answers from a script.
@MainActor
final class MockOpener: URLOpening {
    struct Call: Equatable {
        let url: URL
        let universalLinksOnly: Bool
    }

    private(set) var calls: [Call] = []
    /// URLs (as strings) that "succeed". Everything else fails.
    var succeeding: Set<String>

    init(succeeding: Set<String> = []) {
        self.succeeding = succeeding
    }

    func open(_ url: URL, universalLinksOnly: Bool) async -> Bool {
        calls.append(Call(url: url, universalLinksOnly: universalLinksOnly))
        return succeeding.contains(url.absoluteString)
    }
}

/// Suspends on the first call until the test releases it.
@MainActor
final class GatedOpener: URLOpening {
    private(set) var callCount = 0
    private var continuation: CheckedContinuation<Bool, Never>?

    func open(_ url: URL, universalLinksOnly: Bool) async -> Bool {
        callCount += 1
        return await withCheckedContinuation { continuation = $0 }
    }

    func waitUntilCalled() async {
        while continuation == nil { await Task.yield() }
    }

    func release(result: Bool) {
        continuation?.resume(returning: result)
        continuation = nil
    }
}

@MainActor
final class MockBrowser: BrowserPresenting {
    private(set) var presented: [URL] = []
    /// When `false`, presentation fails (no window, browser already on screen).
    var canPresent = true

    func presentInAppBrowser(_ url: URL) -> Bool {
        guard canPresent else { return false }
        presented.append(url)
        return true
    }
}

/// A driving monitor the test drives by hand.
@MainActor
final class ManualDrivingMonitor: DrivingStateMonitoring {
    private(set) var startCount = 0
    private(set) var stopCount = 0
    private var onChange: (@MainActor (DrivingState) -> Void)?

    var isRunning: Bool { onChange != nil }

    func start(onChange: @escaping @MainActor (DrivingState) -> Void) {
        startCount += 1
        self.onChange = onChange
    }

    func stop() {
        stopCount += 1
        onChange = nil
    }

    func report(_ state: DrivingState) {
        onChange?(state)
    }
}

@MainActor
final class MockFeedback: FeedbackPlaying {
    private(set) var taps = 0
    func playTap() { taps += 1 }
}

extension ServiceCatalog {
    func required(_ id: ServiceID) -> MediaService {
        guard let service = service(for: id) else { fatalError("Missing \(id) in catalog") }
        return service
    }
}

func url(_ string: String) -> URL { URL(string: string)! }
