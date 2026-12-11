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
    func presentInAppBrowser(_ url: URL) { presented.append(url) }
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
