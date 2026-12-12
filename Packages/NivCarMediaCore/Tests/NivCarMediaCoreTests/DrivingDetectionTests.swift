import Foundation
import Testing
@testable import NivCarMediaCore

@Suite("Driving signal filter")
struct DrivingSignalFilterTests {
    private let confident = MotionReading(automotive: true, confidence: .medium)
    private let lowConfidence = MotionReading(automotive: true, confidence: .low)
    private let walking = MotionReading(automotive: false, confidence: .high)

    @Test("With no readings the state is unknown, never parked")
    func startsUnknown() {
        let filter = DrivingSignalFilter()
        #expect(filter.state(at: 0) == .unknown)
        #expect(filter.holdExpiry(after: 0) == nil)
    }

    @Test("Automotive activity with medium or high confidence means driving",
          arguments: [MotionReading.Confidence.medium, .high])
    func confidentAutomotiveIsDriving(confidence: MotionReading.Confidence) {
        var filter = DrivingSignalFilter()
        filter.record(MotionReading(automotive: true, confidence: confidence), at: 10)
        #expect(filter.state(at: 10) == .driving)
        // Core Motion only reports changes: no new reading means still driving.
        #expect(filter.state(at: 10_000) == .driving)
    }

    @Test("A low-confidence automotive reading does not start a driving state")
    func lowConfidenceDoesNotStart() {
        var filter = DrivingSignalFilter()
        filter.record(lowConfidence, at: 0)
        #expect(filter.state(at: 0) == .unknown)
    }

    @Test("A low-confidence automotive reading keeps an existing driving state")
    func lowConfidenceSustains() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 0)
        filter.record(lowConfidence, at: 30)
        #expect(filter.state(at: 500) == .driving)
    }

    @Test("Driving is held after the evidence stops, then becomes unknown (not parked)")
    func holdThenUnknown() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 100)
        filter.record(walking, at: 200)
        #expect(filter.state(at: 200) == .driving)
        #expect(filter.state(at: 259.9) == .driving)
        #expect(filter.state(at: 260) == .unknown)
        #expect(filter.holdExpiry(after: 200) == 260)
        #expect(filter.holdExpiry(after: 260) == nil)
    }

    @Test("A missing activity counts as end of evidence, with the same hold")
    func nilReadingEndsEvidence() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 0)
        filter.record(nil, at: 5)
        #expect(filter.state(at: 64) == .driving)
        #expect(filter.state(at: 65) == .unknown)
    }

    @Test("Later non-automotive readings do not extend or restart the hold")
    func holdStartsAtFirstEnd() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 0)
        filter.record(walking, at: 10)
        filter.record(nil, at: 50)
        #expect(filter.state(at: 70) == .unknown)
    }

    @Test("Leaving the foreground while driving keeps the driving state for the hold")
    func interruptHolds() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 0)
        filter.interrupt(at: 30)
        #expect(filter.state(at: 45) == .driving)   // quick look at Control Center
        #expect(filter.state(at: 600) == .unknown)  // back ten minutes later: stale data is not trusted
    }

    @Test("Driving again during the hold cancels the pending expiry")
    func drivingAgainClearsHold() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 0)
        filter.record(walking, at: 10)
        filter.record(confident, at: 20)
        #expect(filter.holdExpiry(after: 20) == nil)
        #expect(filter.state(at: 1_000) == .driving)
    }

    @Test("A clock that goes backwards keeps the driving state (safe side)")
    func clockBackwards() {
        var filter = DrivingSignalFilter(holdDuration: 60)
        filter.record(confident, at: 1_000)
        filter.record(walking, at: 1_010)
        #expect(filter.state(at: 5) == .driving)
    }

    @Test("Interrupting with no driving evidence changes nothing")
    func interruptWithoutEvidence() {
        var filter = DrivingSignalFilter()
        filter.interrupt(at: 0)
        #expect(filter.state(at: 0) == .unknown)
        #expect(filter.holdExpiry(after: 0) == nil)
    }

    @Test("A negative hold duration is treated as zero")
    func negativeHold() {
        var filter = DrivingSignalFilter(holdDuration: -5)
        filter.record(confident, at: 0)
        filter.record(walking, at: 1)
        #expect(filter.state(at: 1) == .unknown)
    }
}

@Suite("Driving monitors for tests and previews")
@MainActor
struct DrivingMonitorDoublesTests {
    @Test("FixedDrivingMonitor reports its state as soon as it starts")
    func fixedReports() {
        var received: [DrivingState] = []
        FixedDrivingMonitor(.driving).start { received.append($0) }
        #expect(received == [.driving])
    }

    @Test("NoDrivingMonitor never reports, so the state stays unknown")
    func noneReports() {
        var received: [DrivingState] = []
        NoDrivingMonitor().start { received.append($0) }
        #expect(received.isEmpty)
    }
}
