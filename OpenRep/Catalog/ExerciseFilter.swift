import Foundation

struct ExerciseFilter: Equatable {
    enum Mechanic: String, CaseIterable, Identifiable {
        case any, compound, isolation
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    var muscles: Set<String> = []
    /// When on, a muscle filter also matches exercises that only work it as a secondary muscle.
    var includeSecondaryMuscles = false
    var equipment: Set<String> = []
    var patterns: Set<String> = []
    var difficulties: Set<String> = []
    var mechanic: Mechanic = .any
    var favoritesOnly = false
    var unilateralOnly = false

    var activeCount: Int {
        muscles.count + equipment.count + patterns.count + difficulties.count
            + (mechanic == .any ? 0 : 1) + (favoritesOnly ? 1 : 0) + (unilateralOnly ? 1 : 0)
    }

    var isActive: Bool { activeCount > 0 }

    func matches(_ exercise: Exercise, favorites: Set<String>) -> Bool {
        if favoritesOnly && !favorites.contains(exercise.id) { return false }
        if unilateralOnly && !exercise.isUnilateral { return false }
        if !muscles.isEmpty {
            let worked = includeSecondaryMuscles
                ? exercise.primaryMuscles + exercise.secondaryMuscles
                : exercise.primaryMuscles
            if muscles.isDisjoint(with: worked) { return false }
        }
        if !equipment.isEmpty && equipment.isDisjoint(with: exercise.equipment) { return false }
        if !patterns.isEmpty && patterns.isDisjoint(with: exercise.movementPattern) { return false }
        if !difficulties.isEmpty {
            guard let level = exercise.difficulty, difficulties.contains(level) else { return false }
        }
        if mechanic != .any && exercise.mechanic?.lowercased() != mechanic.rawValue { return false }
        return true
    }
}
