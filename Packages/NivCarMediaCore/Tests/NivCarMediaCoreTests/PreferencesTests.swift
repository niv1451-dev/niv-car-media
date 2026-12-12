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
}
