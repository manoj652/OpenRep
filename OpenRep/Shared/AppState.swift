import Foundation
import Observation

enum AppTab: Hashable {
    case exercises, workout, history, settings
}

@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .exercises
}

/// Favourite exercise IDs, kept in UserDefaults.
@MainActor
@Observable
final class FavoritesStore {
    private static let key = "favoriteExerciseIDs"
    private(set) var ids: Set<String>
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.ids = Set(defaults.stringArray(forKey: Self.key) ?? [])
    }

    func contains(_ id: String) -> Bool { ids.contains(id) }

    func toggle(_ id: String) {
        if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
        defaults.set(Array(ids).sorted(), forKey: Self.key)
    }
}

/// Rest countdown shown under the active workout. Runs in the foreground only.
@MainActor
@Observable
final class RestTimer {
    static let storageKey = "restSeconds"
    static let defaultSeconds = 90

    private(set) var endDate: Date?
    private(set) var totalSeconds = 0
    /// Bumped each time a countdown reaches zero, to drive a haptic.
    private(set) var finishedCount = 0

    var isRunning: Bool { endDate != nil }

    func start(seconds: Int) {
        guard seconds > 0 else { return }
        totalSeconds = seconds
        endDate = Date.now.addingTimeInterval(TimeInterval(seconds))
    }

    func adjust(by seconds: Int) {
        guard let end = endDate else { return }
        let newEnd = end.addingTimeInterval(TimeInterval(seconds))
        if newEnd <= .now {
            stop()
        } else {
            endDate = newEnd
            totalSeconds = max(1, totalSeconds + seconds)
        }
    }

    func stop() { endDate = nil }

    func finish() {
        endDate = nil
        finishedCount += 1
    }
}
