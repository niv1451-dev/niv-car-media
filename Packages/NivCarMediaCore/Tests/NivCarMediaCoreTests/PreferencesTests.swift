import Foundation
import Testing
@testable import NivCarMediaCore

@Suite("User preferences")
struct UserPreferencesTests {
    let catalog = ServiceCatalog.standard

    private func decode(_ json: String) throws -> UserPreferences {
        try JSONDecoder().decode(UserPreferences.self, from: Data(json.utf8))
    }

    @Test("Defaults: catalog order, nothing favorite or hidden, safety on")
    func defaults() {
        let prefs = UserPreferences.defaults(for: catalog)
        #expect(prefs.order == catalog.ids)
        #expect(prefs.favorites.isEmpty && prefs.hidden.isEmpty)
        #expect(prefs.filter == .all && prefs.openMode == .preferApp)
        #expect(prefs.showClock && prefs.showSafetyNotice && prefs.hapticsEnabled)
        #expect(prefs.schemaVersion == UserPreferences.currentSchemaVersion)
    }

    @Test("JSON round trip preserves everything")
    func roundTrip() throws {
        let original = UserPreferences(
            order: [.netflix, .waze, .youtube, .googleMaps, .tiktok, .channel13],
            favorites: [.waze, .netflix], hidden: [.tiktok], filter: .favorites, openMode: .inAppBrowser,
            showClock: false, showSafetyNotice: false, hapticsEnabled: false
        )
        let data = try JSONEncoder().encode(original)
        #expect(try JSONDecoder().decode(UserPreferences.self, from: data) == original)
    }

    @Test("An empty object decodes to defaults")
    func emptyObject() throws {
        #expect(try decode("{}") == UserPreferences())
    }

    @Test("Unknown service IDs and enum values are ignored, not fatal")
    func lenientDecoding() throws {
        let prefs = try decode("""
        {"order":["waze","myspace","youtube"],"favorites":["vine","waze"],"filter":"recent",
         "openMode":"teleport","showClock":"yes","hapticsEnabled":false}
        """)
        #expect(prefs.order == [.waze, .youtube])
        #expect(prefs.favorites == [.waze])
        #expect(prefs.filter == .all)
        #expect(prefs.openMode == .preferApp)
        #expect(prefs.showClock == true)
        #expect(prefs.hapticsEnabled == false)
    }

    @Test("Legacy safety toggle is ignored when reading older saved preferences")
    func ignoresLegacySafetyToggle() throws {
        let prefs = try decode("{\"confirmBeforeParkedOnly\":false,\"showClock\":false}")
        #expect(prefs.showClock == false)
        #expect(prefs == UserPreferences(showClock: false))
    }

    @Test("Reconcile drops unknown and duplicate IDs and appends new services")
    func reconcile() {
        let stored = UserPreferences(order: [.netflix, .waze, .netflix], favorites: [.tiktok, .netflix, .netflix], hidden: [.waze])
        let fixed = stored.reconciled(with: catalog)
        #expect(fixed.order == [.netflix, .waze, .youtube, .googleMaps, .tiktok, .channel13])
        #expect(fixed.favorites == [.netflix, .tiktok]) // display order
        #expect(fixed.hidden == [.waze])
    }

    @Test("Reconcile against a smaller catalog removes services that no longer exist")
    func reconcileWithSmallerCatalog() {
        let small = ServiceCatalog(services: [catalog.required(.waze), catalog.required(.youtube)])
        let fixed = UserPreferences(order: catalog.ids, favorites: [.netflix, .youtube], hidden: [.channel13]).reconciled(with: small)
        #expect(fixed.order == [.youtube, .waze])
        #expect(fixed.favorites == [.youtube])
        #expect(fixed.hidden.isEmpty)
    }
}

@Suite("Preferences backward and forward compatibility")
struct PreferencesCompatibilityTests {
    let catalog = ServiceCatalog.standard

    private func decode(_ json: String) throws -> UserPreferences {
        try JSONDecoder().decode(UserPreferences.self, from: Data(json.utf8))
    }

    @Test("One bad entry in a list does not discard the user's other favorites")
    func badEntryInList() throws {
        let prefs = try decode(#"{"favorites":["waze",42,null,{"x":1},"netflix","nope"],"hidden":["tiktok",true]}"#)
        #expect(prefs.favorites == [.waze, .netflix])
        #expect(prefs.hidden == [.tiktok])
    }

    @Test("A list stored with the wrong type falls back to empty, other fields survive")
    func wrongListType() throws {
        let prefs = try decode(#"{"favorites":"waze","showClock":false}"#)
        #expect(prefs.favorites.isEmpty)
        #expect(prefs.showClock == false)
    }

    @Test("Wrong value types fall back to defaults field by field")
    func wrongScalarTypes() throws {
        let prefs = try decode(#"{"showClock":"no","hapticsEnabled":0,"openMode":7,"filter":"favorites"}"#)
        #expect(prefs.showClock == true)
        #expect(prefs.hapticsEnabled == true)
        #expect(prefs.openMode == .preferApp)
        #expect(prefs.filter == .favorites)
    }

    @Test("A file written by a newer app version still loads what this version understands")
    func newerSchema() throws {
        let prefs = try decode(#"""
        {"schemaVersion":7,"order":["netflix","waze","futureService"],"favorites":["netflix"],
         "filter":"favorites","openMode":"inAppBrowser","newSetting":{"nested":[1,2]}}
        """#).reconciled(with: catalog)
        #expect(prefs.schemaVersion == UserPreferences.currentSchemaVersion)
        #expect(Array(prefs.order.prefix(2)) == [.netflix, .waze])
        #expect(prefs.order.count == catalog.ids.count)
        #expect(prefs.favorites == [.netflix])
        #expect(prefs.openMode == .inAppBrowser)
    }

    @Test("The version 0.1.0 file format (with the removed safety toggle) loads unchanged")
    func version010Format() throws {
        let prefs = try decode(#"""
        {"confirmBeforeParkedOnly":false,"favorites":["maps"],"filter":"all","hapticsEnabled":true,
         "hidden":["channel13"],"openMode":"systemBrowser","order":["maps","youtube","waze","tiktok","netflix","channel13"],
         "schemaVersion":1,"showClock":false,"showSafetyNotice":true}
        """#)
        #expect(prefs.favorites == [.googleMaps])
        #expect(prefs.hidden == [.channel13])
        #expect(prefs.order.first == .googleMaps)
        #expect(prefs.openMode == .systemBrowser)
        #expect(prefs.showClock == false)
    }

    @Test("The encoded format keeps the stable keys and raw IDs the web app also uses")
    func encodedKeys() throws {
        let data = try JSONEncoder().encode(UserPreferences(order: [.googleMaps], favorites: [.googleMaps]))
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == [
            "schemaVersion", "order", "favorites", "hidden", "filter", "openMode",
            "showClock", "showSafetyNotice", "hapticsEnabled", "theme", "asksIfDriver",
        ])
        #expect(object["favorites"] as? [String] == ["maps"])
        #expect(object["theme"] as? String == "noir")
    }
}

@Suite("Design choice (theme)")
struct ThemePreferenceTests {
    let catalog = ServiceCatalog.standard

    private func decode(_ json: String) throws -> UserPreferences {
        try JSONDecoder().decode(UserPreferences.self, from: Data(json.utf8))
    }

    @Test("A first install opens in design 1 (Noir) with the driver question on")
    func firstInstall() {
        let prefs = UserPreferences.defaults(for: catalog)
        #expect(prefs.theme == .noir)
        #expect(AppTheme.default == .noir)
        #expect(prefs.asksIfDriver)
    }

    @Test("The stored names of the four designs never change (saved choices must keep loading)")
    func stableRawValues() {
        #expect(AppTheme.allCases.map(\.rawValue) == ["noir", "grandTouring", "corsa", "pure"])
    }

    @Test("Every design is saved and loaded", arguments: AppTheme.allCases)
    func roundTrip(theme: AppTheme) throws {
        let original = UserPreferences(order: catalog.ids, favorites: [.waze], theme: theme)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: data)
        #expect(decoded.theme == theme)
        #expect(decoded == original)
    }

    @Test("A missing, unknown, numeric, null or malformed design loads design 1", arguments: [
        #"{}"#, #"{"theme":"neon"}"#, #"{"theme":"NOIR"}"#, #"{"theme":3}"#,
        #"{"theme":null}"#, #"{"theme":["corsa"]}"#, #"{"theme":{"name":"pure"}}"#, #"{"theme":""}"#,
    ])
    func invalidThemeFallsBack(json: String) throws {
        #expect(try decode(json).theme == .noir)
    }

    @Test("A bad design value does not disturb the user's other settings")
    func badThemeKeepsOthers() throws {
        let prefs = try decode(#"{"theme":42,"favorites":["waze"],"showClock":false,"openMode":"systemBrowser"}"#)
        #expect(prefs.theme == .noir)
        #expect(prefs.favorites == [.waze])
        #expect(prefs.showClock == false)
        #expect(prefs.openMode == .systemBrowser)
    }

    @Test("The driver-question setting falls back to on when missing or malformed", arguments: [
        (#"{}"#, true), (#"{"asksIfDriver":false}"#, false), (#"{"asksIfDriver":true}"#, true),
        (#"{"asksIfDriver":"no"}"#, true), (#"{"asksIfDriver":0}"#, true), (#"{"asksIfDriver":null}"#, true),
    ])
    func asksIfDriverDecoding(json: String, expected: Bool) throws {
        #expect(try decode(json).asksIfDriver == expected)
    }

    @Test("A preferences file from version 0.1.13 (before designs) updates without losing anything")
    func updateFrom0113() throws {
        let prefs = try decode(#"""
        {"favorites":["netflix","waze"],"filter":"favorites","hapticsEnabled":false,"hidden":["tiktok"],
         "openMode":"inAppBrowser","order":["netflix","waze","youtube","maps","tiktok","channel13"],
         "schemaVersion":1,"showClock":false,"showSafetyNotice":false}
        """#).reconciled(with: catalog)
        #expect(prefs.order == [.netflix, .waze, .youtube, .googleMaps, .tiktok, .channel13])
        #expect(prefs.favorites == [.netflix, .waze])
        #expect(prefs.hidden == [.tiktok])
        #expect(prefs.filter == .favorites)
        #expect(prefs.openMode == .inAppBrowser)
        #expect(!prefs.showClock && !prefs.showSafetyNotice && !prefs.hapticsEnabled)
        #expect(prefs.theme == .noir)
        #expect(prefs.asksIfDriver)
    }

    @Test("A design chosen by the user survives a relaunch through UserDefaults", arguments: AppTheme.allCases)
    func survivesRelaunch(theme: AppTheme) throws {
        let suite = "niv.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        try UserDefaultsPreferencesStore(defaults: defaults).save(UserPreferences(order: catalog.ids, theme: theme))
        let relaunched = UserDefaultsPreferencesStore(defaults: defaults)
        #expect(relaunched.load()?.theme == theme)
        defaults.removePersistentDomain(forName: suite)
    }
}

@Suite("Preferences store")
struct PreferencesStoreTests {
    private func makeStore() throws -> (UserDefaultsPreferencesStore, UserDefaults) {
        let suite = "niv.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        return (UserDefaultsPreferencesStore(defaults: defaults), defaults)
    }

    @Test("Nothing stored loads as nil")
    func emptyLoad() throws {
        let (store, _) = try makeStore()
        #expect(store.load() == nil)
    }

    @Test("Save, load and reset")
    func saveLoadReset() throws {
        let (store, _) = try makeStore()
        let prefs = UserPreferences(order: [.waze], favorites: [.waze], openMode: .systemBrowser)
        try store.save(prefs)
        #expect(store.load() == prefs)
        store.reset()
        #expect(store.load() == nil)
    }

    @Test("Corrupted data loads as nil instead of crashing")
    func corruptedData() throws {
        let (store, defaults) = try makeStore()
        defaults.set(Data("not json".utf8), forKey: UserDefaultsPreferencesStore.defaultKey)
        #expect(store.load() == nil)
    }

    @Test("Unreadable data is backed up before defaults can overwrite it")
    func corruptedDataIsBackedUp() throws {
        let (store, defaults) = try makeStore()
        let key = UserDefaultsPreferencesStore.defaultKey
        let corrupt = Data("[1,2,3]".utf8)
        defaults.set(corrupt, forKey: key)
        #expect(store.load() == nil)
        try store.save(UserPreferences(order: [.waze]))
        #expect(defaults.data(forKey: key + UserDefaultsPreferencesStore.backupSuffix) == corrupt)
        #expect(store.load()?.order == [.waze])
    }

    @Test("A new store over the same defaults (an app relaunch) reads what the previous one saved")
    func relaunchReadsSavedData() throws {
        let (first, defaults) = try makeStore()
        let prefs = UserPreferences(
            order: [.tiktok, .waze], favorites: [.waze], hidden: [.tiktok],
            filter: .favorites, openMode: .inAppBrowser, showClock: false
        )
        try first.save(prefs)
        let second = UserDefaultsPreferencesStore(defaults: defaults)
        #expect(second.load() == prefs)
    }
}
