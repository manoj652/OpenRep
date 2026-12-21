import Foundation
import Observation

/// Loads the MoveKit exercise catalog and keeps it in memory.
///
/// Order on launch: cached download → copy bundled with the app (see scripts/fetch-exercises.sh) → network.
/// "Refresh" always tries the network first and keeps the current data if that fails.
@MainActor
@Observable
final class ExerciseCatalog {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    static let remoteURL = URL(string: "https://movekit-dev.github.io/exercise-database/data/exercises.json")!
    static let defaultLicense = CatalogLicense(
        name: "CC BY 4.0",
        url: "https://creativecommons.org/licenses/by/4.0/",
        attribution: "MoveKit, https://movekit.com",
        note: "Data only. This licence grants no rights to MoveKit media or posters."
    )

    private(set) var exercises: [Exercise] = []
    private(set) var state: LoadState = .idle
    private(set) var license: CatalogLicense = ExerciseCatalog.defaultLicense
    private(set) var lastUpdated: Date?
    private(set) var refreshError: String?

    // Filter facets, rebuilt whenever the catalog changes.
    private(set) var muscles: [String] = []
    private(set) var equipment: [String] = []
    private(set) var patterns: [String] = []
    private(set) var difficulties: [String] = []

    private var byID: [String: Exercise] = [:]

    init() {}

    /// For previews and tests.
    init(exercises: [Exercise]) {
        apply(exercises: exercises, license: nil)
        state = .loaded
    }

    func exercise(id: String) -> Exercise? { byID[id] }

    func loadIfNeeded() async {
        guard exercises.isEmpty, state != .loading else { return }
        state = .loading
        if loadFromDisk() {
            state = .loaded
            return
        }
        await download()
    }

    func refresh() async {
        guard state != .loading else { return }
        state = .loading
        await download()
    }

    // MARK: - Loading

    private func download() async {
        refreshError = nil
        do {
            var request = URLRequest(url: Self.remoteURL)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.timeoutInterval = 30
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            try decodeAndApply(data)
            saveCache(data)
            lastUpdated = .now
            state = .loaded
        } catch {
            if exercises.isEmpty, loadFromDisk() {
                refreshError = error.localizedDescription
                state = .loaded
            } else if exercises.isEmpty {
                state = .failed(error.localizedDescription)
            } else {
                refreshError = error.localizedDescription
                state = .loaded
            }
        }
    }

    private func loadFromDisk() -> Bool {
        if let data = try? Data(contentsOf: Self.cacheURL), (try? decodeAndApply(data)) != nil {
            lastUpdated = (try? FileManager.default.attributesOfItem(atPath: Self.cacheURL.path)[.modificationDate]) as? Date
            return true
        }
        if let bundled = Bundle.main.url(forResource: "exercises", withExtension: "json"),
           let data = try? Data(contentsOf: bundled),
           (try? decodeAndApply(data)) != nil {
            lastUpdated = nil
            return true
        }
        return false
    }

    private func decodeAndApply(_ data: Data) throws {
        let file = try JSONDecoder().decode(ExerciseCatalogFile.self, from: data)
        guard !file.exercises.isEmpty else { throw CatalogError.empty }
        apply(exercises: file.exercises, license: file.license)
    }

    private func apply(exercises newValue: [Exercise], license newLicense: CatalogLicense?) {
        exercises = newValue.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        byID = Dictionary(newValue.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        if let newLicense { license = newLicense }
        muscles = Self.facet(newValue.flatMap { $0.primaryMuscles + $0.secondaryMuscles })
        equipment = Self.facet(newValue.flatMap(\.equipment))
        patterns = Self.facet(newValue.flatMap(\.movementPattern))
        let order = ["beginner", "intermediate", "advanced"]
        difficulties = Self.facet(newValue.compactMap(\.difficulty)).sorted {
            (order.firstIndex(of: $0.lowercased()) ?? 99) < (order.firstIndex(of: $1.lowercased()) ?? 99)
        }
    }

    private static func facet(_ values: [String]) -> [String] {
        Array(Set(values.filter { !$0.isEmpty })).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private func saveCache(_ data: Data) {
        let folder = Self.cacheURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: Self.cacheURL, options: .atomic)
    }

    private static var cacheURL: URL {
        URL.applicationSupportDirectory
            .appending(path: "Catalog", directoryHint: .isDirectory)
            .appending(path: "exercises.json")
    }

    enum CatalogError: LocalizedError {
        case empty
        var errorDescription: String? { "The exercise file had no exercises." }
    }
}
