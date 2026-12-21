import Foundation

/// One exercise from the MoveKit Open Exercise Database (exercise metadata is CC BY 4.0).
///
/// Decoding is deliberately forgiving: unknown fields are ignored, missing arrays become empty,
/// and `id` may arrive as a number or a string.
struct Exercise: Identifiable, Hashable, Sendable, Decodable {
    let id: String
    let slug: String
    let name: String
    let aliases: [String]
    let primaryMuscles: [String]
    let secondaryMuscles: [String]
    let equipment: [String]
    let movementPattern: [String]
    let difficulty: String?
    let durationSeconds: Double?
    let implementsNeeded: Int?
    let url: URL?
    /// Watermarked evaluation preview. Not licensed for production use; see README.
    let poster: URL?
    let met: Double?
    let mechanic: String?
    let forceType: String?
    let isUnilateral: Bool

    enum CodingKeys: String, CodingKey {
        case id, slug, name, aliases, primaryMuscles, secondaryMuscles, equipment
        case movementPattern, difficulty, durationSeconds, implementsNeeded
        case url, poster, met, mechanic, forceType, isUnilateral
    }

    init(
        id: String,
        slug: String,
        name: String,
        aliases: [String] = [],
        primaryMuscles: [String] = [],
        secondaryMuscles: [String] = [],
        equipment: [String] = [],
        movementPattern: [String] = [],
        difficulty: String? = nil,
        durationSeconds: Double? = nil,
        implementsNeeded: Int? = nil,
        url: URL? = nil,
        poster: URL? = nil,
        met: Double? = nil,
        mechanic: String? = nil,
        forceType: String? = nil,
        isUnilateral: Bool = false
    ) {
        self.id = id
        self.slug = slug
        self.name = name
        self.aliases = aliases
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.movementPattern = movementPattern
        self.difficulty = difficulty
        self.durationSeconds = durationSeconds
        self.implementsNeeded = implementsNeeded
        self.url = url
        self.poster = poster
        self.met = met
        self.mechanic = mechanic
        self.forceType = forceType
        self.isUnilateral = isUnilateral
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let text = try? c.decode(String.self, forKey: .id) {
            id = text
        } else if let number = try? c.decode(Int.self, forKey: .id) {
            id = String(number)
        } else {
            id = try c.decode(String.self, forKey: .slug)
        }
        name = try c.decode(String.self, forKey: .name)
        slug = (try? c.decodeIfPresent(String.self, forKey: .slug)) ?? id
        aliases = c.stringArray(.aliases)
        primaryMuscles = c.stringArray(.primaryMuscles)
        secondaryMuscles = c.stringArray(.secondaryMuscles)
        equipment = c.stringArray(.equipment)
        movementPattern = c.stringArray(.movementPattern)
        difficulty = try? c.decodeIfPresent(String.self, forKey: .difficulty)
        durationSeconds = try? c.decodeIfPresent(Double.self, forKey: .durationSeconds)
        implementsNeeded = try? c.decodeIfPresent(Int.self, forKey: .implementsNeeded)
        url = c.url(.url)
        poster = c.url(.poster)
        met = try? c.decodeIfPresent(Double.self, forKey: .met)
        mechanic = try? c.decodeIfPresent(String.self, forKey: .mechanic)
        forceType = try? c.decodeIfPresent(String.self, forKey: .forceType)
        isUnilateral = (try? c.decodeIfPresent(Bool.self, forKey: .isUnilateral)) ?? false
    }

    static func == (lhs: Exercise, rhs: Exercise) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// Short line for list rows, e.g. "Chest · Barbell".
    var summary: String {
        let muscle = primaryMuscles.first
        let gear = equipment.first
        return [muscle, gear].compactMap { $0 }.joined(separator: " · ")
    }

    func matches(search text: String) -> Bool {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        if name.localizedStandardContains(query) { return true }
        if aliases.contains(where: { $0.localizedStandardContains(query) }) { return true }
        if primaryMuscles.contains(where: { $0.localizedStandardContains(query) }) { return true }
        return equipment.contains(where: { $0.localizedStandardContains(query) })
    }
}

private extension KeyedDecodingContainer where Key == Exercise.CodingKeys {
    func stringArray(_ key: Key) -> [String] {
        if let values = try? decodeIfPresent([String].self, forKey: key) { return values }
        if let single = try? decodeIfPresent(String.self, forKey: key), !single.isEmpty { return [single] }
        return []
    }

    func url(_ key: Key) -> URL? {
        guard let text = try? decodeIfPresent(String.self, forKey: key), !text.isEmpty else { return nil }
        return URL(string: text)
    }
}

/// Top-level shape of `exercises.json`.
struct ExerciseCatalogFile: Decodable, Sendable {
    let count: Int?
    let license: CatalogLicense?
    let exercises: [Exercise]
}

struct CatalogLicense: Decodable, Hashable, Sendable {
    let name: String?
    let url: String?
    let attribution: String?
    let note: String?
}
