import Foundation
import Testing
@testable import NivCarMediaCore

/// The driver keeps the 0.1.x result: video is blocked while driving. Only a
/// declared passenger, during a drive, opens video (owner decision of 2026-12-12).
@Suite("Safety policy: driver question")
struct DriverQuestionPolicyTests {
    let catalog = ServiceCatalog.standard
    let states: [DrivingState] = [.unknown, .parked, .driving]

    @Test("Question off: every service and motion state decides exactly as in 0.1.x, whatever was answered")
    func questionOffMatchesLegacy() {
        for service in catalog.services {
            for state in states {
                let legacy = SafetyPolicy.decision(for: service, drivingState: state)
                for occupant in [OccupantDeclaration.unanswered, .driver, .passenger] {
                    #expect(
                        SafetyPolicy.decision(for: service, drivingState: state, occupant: occupant, asksIfDriver: false) == legacy,
                        "\(service.id) \(state) \(occupant)"
                    )
                }
            }
        }
    }

    @Test("Answer 'driver': every result is exactly as in 0.1.x")
    func driverMatchesLegacy() {
        for service in catalog.services {
            for state in states {
                #expect(
                    SafetyPolicy.decision(for: service, drivingState: state, occupant: .driver, asksIfDriver: true)
                        == SafetyPolicy.decision(for: service, drivingState: state),
                    "\(service.id) \(state)"
                )
            }
        }
    }

    @Test("Question on and unanswered: only video while driving asks; everything else is unchanged")
    func unansweredAsksOnlyForVideoWhileDriving() {
        for service in catalog.services {
            for state in states {
                let result = SafetyPolicy.decision(for: service, drivingState: state, occupant: .unanswered, asksIfDriver: true)
                if service.drivingUsage == .parkedOnly && state == .driving {
                    #expect(result == .askIfDriver, "\(service.id)")
                } else {
                    #expect(result == SafetyPolicy.decision(for: service, drivingState: state), "\(service.id) \(state)")
                }
            }
        }
    }

    @Test("A declared passenger opens every service while driving; nothing else changes")
    func passengerOpensEverythingWhileDriving() {
        for service in catalog.services {
            for state in states {
                let result = SafetyPolicy.decision(for: service, drivingState: state, occupant: .passenger, asksIfDriver: true)
                if state == .driving {
                    #expect(result == .proceed, "\(service.id)")
                } else {
                    // Passenger mode exists only during a drive: parked and
                    // unknown keep their 0.1.x result (unknown asks to confirm parked).
                    #expect(result == SafetyPolicy.decision(for: service, drivingState: state), "\(service.id) \(state)")
                }
            }
        }
    }

    @Test("Passenger viewing is on (owner decision of 2026-12-12)")
    func passengerSwitchIsOn() {
        #expect(SafetyPolicy.passengerVideoWhileDrivingEnabled == true)
    }

    @Test("The switch changes only 'passenger + video + driving', and never the driver", arguments: [false, true])
    func switchChangesOnlyThePassengerCase(enabled: Bool) {
        for service in catalog.services {
            for state in states {
                let legacy = SafetyPolicy.decision(for: service, drivingState: state)
                let passenger = SafetyPolicy.decision(
                    for: service, drivingState: state, occupant: .passenger, asksIfDriver: true, passengerVideoEnabled: enabled
                )
                if enabled && service.drivingUsage == .parkedOnly && state == .driving {
                    #expect(passenger == .proceed, "\(service.id)")
                } else {
                    #expect(passenger == legacy, "\(service.id) \(state)")
                }
                // The driver, and anyone with the question off, keep the 0.1.x
                // result whatever the switch says: video blocked while driving.
                let driver = SafetyPolicy.decision(
                    for: service, drivingState: state, occupant: .driver, asksIfDriver: true, passengerVideoEnabled: enabled
                )
                #expect(driver == legacy, "\(service.id) \(state)")
                for occupant in [OccupantDeclaration.unanswered, .driver, .passenger] {
                    let questionOff = SafetyPolicy.decision(
                        for: service, drivingState: state, occupant: occupant, asksIfDriver: false, passengerVideoEnabled: enabled
                    )
                    #expect(questionOff == legacy, "\(service.id) \(state) \(occupant)")
                }
                // Nobody answered yet: ask first, never open.
                let unanswered = SafetyPolicy.decision(
                    for: service, drivingState: state, occupant: .unanswered, asksIfDriver: true, passengerVideoEnabled: enabled
                )
                #expect(unanswered != .proceed || legacy == .proceed, "\(service.id) \(state)")
            }
        }
    }

    @Test("Video while driving is blocked for the driver: the one rule no switch changes")
    func driverVideoWhileDrivingIsBlocked() {
        for service in catalog.services where service.drivingUsage == .parkedOnly {
            #expect(SafetyPolicy.decision(for: service, drivingState: .driving) == .blockedWhileDriving, "\(service.id)")
            #expect(
                SafetyPolicy.decision(for: service, drivingState: .driving, occupant: .driver, asksIfDriver: true) == .blockedWhileDriving,
                "\(service.id)"
            )
        }
    }
}

@Suite("Driver question and passenger mode")
@MainActor
struct PassengerModeTests {
    let catalog = ServiceCatalog.standard

    /// A fresh install: default preferences, so the question is on.
    private func makeModel(
        store: InMemoryPreferencesStore = InMemoryPreferencesStore(),
        opener: MockOpener = MockOpener(succeeding: ["https://waze.com/ul", "https://www.youtube.com/"]),
        monitor: ManualDrivingMonitor = ManualDrivingMonitor()
    ) -> HomeViewModel {
        let model = HomeViewModel(
            catalog: catalog, store: store, opener: opener, browser: MockBrowser(), drivingMonitor: monitor
        )
        model.setDrivingMonitoringActive(true)
        return model
    }

    @Test("A fresh install asks 'are you the driver?' when video is tapped while driving, and opens nothing")
    func asksOnFirstVideoTap() async {
        let opener = MockOpener()
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        await model.select(catalog.required(.youtube))
        #expect(model.pendingDriverQuestion?.id == .youtube)
        #expect(model.isAskingIfDriver)
        #expect(model.notice == nil)
        #expect(model.pendingParkedConfirmation == nil)
        #expect(opener.calls.isEmpty)
    }

    @Test("Dismissing the question opens nothing and asks again on the next tap")
    func dismissOpensNothing() async {
        let opener = MockOpener()
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        await model.select(catalog.required(.netflix))
        model.isAskingIfDriver = false
        #expect(model.pendingDriverQuestion == nil)
        #expect(model.occupant == .unanswered)
        await model.select(catalog.required(.netflix))
        #expect(model.pendingDriverQuestion?.id == .netflix)
        #expect(opener.calls.isEmpty)
    }

    @Test("Answering 'driver' blocks video and does not ask again during the same drive")
    func driverIsBlockedAndNotAskedAgain() async {
        let opener = MockOpener()
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: true)
        #expect(model.notice?.kind == .blockedWhileDriving(.youtube))
        #expect(model.occupant == .driver)
        #expect(!model.isPassengerMode)

        model.notice = nil
        await model.select(catalog.required(.tiktok))
        #expect(model.pendingDriverQuestion == nil)
        #expect(model.notice?.kind == .blockedWhileDriving(.tiktok))
        #expect(opener.calls.isEmpty)
    }

    @Test("Answering 'passenger' asks for an explicit confirmation; cancelling opens nothing")
    func passengerNeedsConfirmation() async {
        let opener = MockOpener()
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        let netflix = catalog.required(.netflix)
        await model.select(netflix)
        await model.answerDriverQuestion(netflix, isDriver: false)
        #expect(model.pendingPassengerConfirmation?.id == .netflix)
        #expect(model.isConfirmingPassenger)
        #expect(model.occupant == .unanswered)
        #expect(!model.isPassengerMode)

        model.cancelDriverQuestion()
        #expect(model.pendingPassengerConfirmation == nil)
        #expect(model.occupant == .unanswered)
        #expect(opener.calls.isEmpty)
    }

    @Test("A confirmed passenger opens the tapped video at once, and every later one without a question")
    func confirmedPassengerOpensVideo() async {
        let videoLinks: Set<String> = [
            "https://www.youtube.com/", "https://www.tiktok.com/", "https://www.netflix.com/", "https://13tv.co.il/tv-guide/",
        ]
        let opener = MockOpener(succeeding: videoLinks)
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        #expect(opener.calls.isEmpty)
        await model.answerDriverQuestion(youtube, isDriver: false)
        // "No" alone opens nothing: the passenger confirms first.
        #expect(opener.calls.isEmpty)
        await model.confirmPassenger(youtube)

        #expect(model.isPassengerMode)
        #expect(model.occupant == .passenger)
        #expect(model.notice == nil)
        #expect(model.pendingDriverQuestion == nil)
        #expect(model.pendingPassengerConfirmation == nil)
        #expect(opener.calls.map(\.url) == [url("https://www.youtube.com/")])

        // The other three video services: no new question, no notice, opened.
        for id in [ServiceID.tiktok, .netflix, .channel13] {
            await model.select(catalog.required(id))
            #expect(model.pendingDriverQuestion == nil, "\(id)")
            #expect(model.pendingPassengerConfirmation == nil, "\(id)")
            #expect(model.pendingParkedConfirmation == nil, "\(id)")
            #expect(model.notice == nil, "\(id)")
        }
        #expect(opener.calls.map(\.url) == [
            url("https://www.youtube.com/"), url("https://www.tiktok.com/"),
            url("https://www.netflix.com/"), url("https://13tv.co.il/tv-guide/"),
        ])
    }

    @Test("Navigation opens while driving with no question, for the driver and in passenger mode")
    func navigationNeverAsks() async {
        let opener = MockOpener(succeeding: ["https://waze.com/ul", "https://www.youtube.com/"])
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        await model.select(catalog.required(.waze))
        #expect(model.pendingDriverQuestion == nil)
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul")])

        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: false)
        await model.confirmPassenger(youtube)
        await model.select(catalog.required(.waze))
        #expect(model.notice == nil)
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul"), url("https://www.youtube.com/"), url("https://waze.com/ul")])
    }

    @Test("The end of the drive forgets the answer, so the next drive asks again", arguments: [DrivingState.unknown, .parked])
    func driveEndForgetsAnswer(endState: DrivingState) async {
        let monitor = ManualDrivingMonitor()
        let model = makeModel(monitor: monitor)
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: false)
        await model.confirmPassenger(youtube)
        #expect(model.isPassengerMode)

        monitor.report(endState)
        #expect(model.occupant == .unanswered)
        #expect(!model.isPassengerMode)

        monitor.report(.driving)
        model.notice = nil
        await model.select(youtube)
        #expect(model.pendingDriverQuestion?.id == .youtube)
    }

    @Test("A drive that ends while the question is open closes it; a late answer opens nothing without a parked confirmation")
    func driveEndsDuringQuestion() async {
        let opener = MockOpener(succeeding: ["https://www.youtube.com/"])
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        monitor.report(.unknown)
        #expect(model.pendingDriverQuestion == nil)

        await model.answerDriverQuestion(youtube, isDriver: false)
        #expect(model.pendingPassengerConfirmation == nil)
        #expect(model.pendingParkedConfirmation?.id == .youtube)
        #expect(model.occupant == .unanswered)
        #expect(opener.calls.isEmpty)
    }

    @Test("'I am the driver' ends passenger mode at once and locks video again without asking")
    func declareDriverEndsPassengerMode() async {
        let opener = MockOpener(succeeding: ["https://www.youtube.com/"])
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: false)
        await model.confirmPassenger(youtube)
        #expect(model.isPassengerMode)
        #expect(opener.calls.count == 1)

        model.declareDriver()
        #expect(!model.isPassengerMode)
        #expect(model.occupant == .driver)
        await model.select(youtube)
        #expect(model.pendingDriverQuestion == nil)
        #expect(model.notice?.kind == .blockedWhileDriving(.youtube))
        #expect(opener.calls.count == 1)
    }

    @Test("Turning the question off ends passenger mode and blocks video without asking")
    func turningQuestionOffEndsPassengerMode() async {
        let monitor = ManualDrivingMonitor()
        let store = InMemoryPreferencesStore()
        let model = makeModel(store: store, monitor: monitor)
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: false)
        await model.confirmPassenger(youtube)

        model.asksIfDriver = false
        #expect(store.stored?.asksIfDriver == false)
        #expect(!model.isPassengerMode)
        #expect(model.occupant == .unanswered)
        model.notice = nil
        await model.select(youtube)
        #expect(model.pendingDriverQuestion == nil)
        #expect(model.notice?.kind == .blockedWhileDriving(.youtube))
    }

    @Test("The driver/passenger answer is never saved and is gone after a relaunch")
    func answerIsNeverSaved() async throws {
        let monitor = ManualDrivingMonitor()
        let store = InMemoryPreferencesStore()
        let model = makeModel(store: store, monitor: monitor)
        model.theme = .corsa // something saved, so the stored file exists
        let savesBefore = store.saveCount

        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: false)
        await model.confirmPassenger(youtube)
        #expect(model.isPassengerMode)
        #expect(store.saveCount == savesBefore)

        let data = try JSONEncoder().encode(try #require(store.stored))
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(!object.keys.contains { $0.lowercased().contains("occupant") || $0.lowercased().contains("passenger") })

        let relaunched = makeModel(store: store, monitor: ManualDrivingMonitor())
        #expect(relaunched.occupant == .unanswered)
        #expect(!relaunched.isPassengerMode)
        #expect(relaunched.theme == .corsa)
    }

    @Test("Motion starting while the parked dialog is open still cancels it, with the question on")
    func motionCancelsParkedDialog() async {
        let opener = MockOpener()
        let monitor = ManualDrivingMonitor()
        let model = makeModel(opener: opener, monitor: monitor)
        let tiktok = catalog.required(.tiktok)
        await model.select(tiktok)
        #expect(model.isConfirmingParked)
        monitor.report(.driving)
        #expect(!model.isConfirmingParked)
        #expect(model.notice?.kind == .blockedWhileDriving(.tiktok))
        await model.confirmParked(tiktok)
        #expect(opener.calls.isEmpty)
    }

    @Test("Reset all settings restores design 1 and the question, and forgets the answer")
    func resetRestoresDefaults() async {
        let monitor = ManualDrivingMonitor()
        let store = InMemoryPreferencesStore()
        let model = makeModel(store: store, monitor: monitor)
        model.theme = .pure
        monitor.report(.driving)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: true)

        model.resetAllSettings()
        #expect(model.theme == .noir)
        #expect(model.asksIfDriver)
        #expect(model.occupant == .unanswered)
        #expect(store.stored?.theme == .noir)
    }
}

@Suite("Designs never change safety")
@MainActor
struct ThemeSafetyTests {
    let catalog = ServiceCatalog.standard

    @Test("Choosing a design is saved at once and restored on the next launch", arguments: AppTheme.allCases)
    func themeIsSavedAndRestored(theme: AppTheme) {
        let store = InMemoryPreferencesStore()
        let first = HomeViewModel(catalog: catalog, store: store, opener: MockOpener(), browser: MockBrowser())
        #expect(first.theme == .noir)
        first.theme = theme
        // Choosing design 1 on a fresh install changes nothing, so nothing is saved.
        #expect((store.stored?.theme ?? AppTheme.default) == theme)
        #expect(store.saveCount == (theme == .noir ? 0 : 1))
        let second = HomeViewModel(catalog: catalog, store: store, opener: MockOpener(), browser: MockBrowser())
        #expect(second.theme == theme)
    }

    @Test("Every design gives the same results for video and navigation, for the driver and the passenger", arguments: AppTheme.allCases)
    func sameSafetyInEveryTheme(theme: AppTheme) async {
        let opener = MockOpener(succeeding: ["https://waze.com/ul", "https://www.youtube.com/", "https://www.tiktok.com/"])
        let monitor = ManualDrivingMonitor()
        let model = HomeViewModel(
            catalog: catalog, store: InMemoryPreferencesStore(), opener: opener, browser: MockBrowser(), drivingMonitor: monitor
        )
        model.setDrivingMonitoringActive(true)
        model.theme = theme

        // Unknown motion: video asks for a parked confirmation.
        await model.select(catalog.required(.netflix))
        #expect(model.pendingParkedConfirmation?.id == .netflix)
        model.cancelPendingLaunch()

        // Driving: video asks who is driving, navigation opens.
        monitor.report(.driving)
        await model.select(catalog.required(.channel13))
        #expect(model.pendingDriverQuestion?.id == .channel13)
        model.cancelDriverQuestion()
        await model.select(catalog.required(.waze))
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul")])

        // A passenger in any design opens video.
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.answerDriverQuestion(youtube, isDriver: false)
        await model.confirmPassenger(youtube)
        #expect(model.notice == nil)
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul"), url("https://www.youtube.com/")])

        // "I am the driver" in any design locks video again.
        model.declareDriver()
        await model.select(catalog.required(.tiktok))
        #expect(model.notice?.kind == .blockedWhileDriving(.tiktok))
        #expect(opener.calls.count == 2)
    }

    @Test("The six services, their order and links do not depend on the design", arguments: AppTheme.allCases)
    func catalogIndependentOfTheme(theme: AppTheme) {
        let store = InMemoryPreferencesStore()
        let model = HomeViewModel(catalog: catalog, store: store, opener: MockOpener(), browser: MockBrowser())
        model.toggleFavorite(.waze)
        let before = (model.visibleServices.map(\.id), model.preferences.favorites)
        model.theme = theme
        #expect(model.visibleServices.map(\.id) == before.0)
        #expect(model.preferences.favorites == before.1)
        #expect(model.allServicesInOrder.map(\.webURL) == catalog.services.map(\.webURL))
    }
}
