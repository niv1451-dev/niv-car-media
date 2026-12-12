import Foundation

/// Pure, value-type state of the home screen. All rules for favorites,
/// ordering and visibility live here so they can be unit-tested anywhere.
public struct HomeState: Hashable, Sendable {
    public let catalog: ServiceCatalog
    public private(set) var preferences: UserPreferences

    public init(catalog: ServiceCatalog, preferences: UserPreferences?) {
        self.catalog = catalog
        self.preferences = (preferences ?? .defaults(for: catalog)).reconciled(with: catalog)
    }

    // MARK: Queries

    /// Every service in the user's order, hidden ones included (for the arrange screen).
    public var allServicesInOrder: [MediaService] {
        preferences.order.compactMap(catalog.service(for:))
    }

    /// The tiles to draw on the home screen.
    public var visibleServices: [MediaService] {
        allServicesInOrder.filter { service in
            guard !isHidden(service.id) else { return false }
            return preferences.filter == .all || isFavorite(service.id)
        }
    }

    /// Why the home screen shows no tiles.
    public enum EmptyReason: Hashable, Sendable {
        /// The favorites filter is on and nothing is marked as a favorite.
        case noFavorites
        /// The favorites filter is on and every favorite is hidden.
        case favoritesHidden
        /// Every service is hidden.
        case allHidden
    }

    /// `nil` when at least one tile is visible.
    public var emptyReason: EmptyReason? {
        guard visibleServices.isEmpty else { return nil }
        switch preferences.filter {
        case .favorites:
            return preferences.favorites.isEmpty ? .noFavorites : .favoritesHidden
        case .all:
            return .allHidden
        }
    }

    public func isFavorite(_ id: ServiceID) -> Bool { preferences.favorites.contains(id) }
    public func isHidden(_ id: ServiceID) -> Bool { preferences.hidden.contains(id) }

    // MARK: Mutations

    public mutating func toggleFavorite(_ id: ServiceID) {
        if isFavorite(id) {
            preferences.favorites.removeAll { $0 == id }
        } else {
            preferences.favorites.append(id)
        }
        normalize()
    }

    public mutating func setHidden(_ id: ServiceID, _ hidden: Bool) {
        preferences.hidden.removeAll { $0 == id }
        if hidden { preferences.hidden.append(id) }
        normalize()
    }

    public mutating func setFilter(_ filter: HomeFilter) {
        preferences.filter = filter
    }

    /// Same semantics as SwiftUI's `onMove(perform:)`: `destination` is an
    /// offset in the array *before* the move.
    public mutating func moveServices(fromOffsets source: IndexSet, toOffset destination: Int) {
        preferences.order = preferences.order.moving(fromOffsets: source, toOffset: destination)
        normalize()
    }

    /// Moves one service up (negative) or down (positive). Used by accessibility actions.
    public mutating func moveService(_ id: ServiceID, by delta: Int) {
        guard let index = preferences.order.firstIndex(of: id) else { return }
        let target = min(max(index + delta, 0), preferences.order.count - 1)
        guard target != index else { return }
        preferences.order.remove(at: index)
        preferences.order.insert(id, at: target)
    }

    /// Restores catalog order and un-hides everything. Favorites are kept.
    public mutating func resetLayout() {
        preferences.order = catalog.ids
        preferences.hidden = []
        normalize()
    }

    /// Changes settings that are not structural (toggles, open mode).
    public mutating func updateSettings(_ body: (inout UserPreferences) -> Void) {
        body(&preferences)
        normalize()
    }

    private mutating func normalize() {
        preferences = preferences.reconciled(with: catalog)
    }
}

extension Array {
    /// Platform-independent equivalent of SwiftUI's `move(fromOffsets:toOffset:)`.
    func moving(fromOffsets source: IndexSet, toOffset destination: Int) -> [Element] {
        let validSource = source.filter { indices.contains($0) }
        guard !validSource.isEmpty else { return self }
        let destination = Swift.min(Swift.max(destination, 0), count)

        let moved = validSource.map { self[$0] }
        let before = self[..<destination].indices.filter { !validSource.contains($0) }.map { self[$0] }
        let after = self[destination...].indices.filter { !validSource.contains($0) }.map { self[$0] }
        return before + moved + after
    }
}
