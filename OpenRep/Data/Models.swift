import Foundation
import SwiftData

/// A saved plan you can start again and again.
@Model
final class Routine {
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \RoutineItem.routine)
    var items: [RoutineItem] = []

    init(name: String, createdAt: Date = .now) {
        self.name = name
        self.createdAt = createdAt
    }

    var orderedItems: [RoutineItem] { items.sorted { $0.order < $1.order } }
}

@Model
final class RoutineItem {
    var exerciseID: String
    var exerciseName: String
    var order: Int
    var targetSets: Int
    var targetReps: Int
    var routine: Routine?

    init(exerciseID: String, exerciseName: String, order: Int, targetSets: Int = 3, targetReps: Int = 10) {
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.order = order
        self.targetSets = targetSets
        self.targetReps = targetReps
    }
}

/// A training session. `endedAt == nil` means it is in progress.
@Model
final class Workout {
    var name: String
    var startedAt: Date
    var endedAt: Date?
    var notes: String
    @Relationship(deleteRule: .cascade, inverse: \WorkoutEntry.workout)
    var entries: [WorkoutEntry] = []

    init(name: String, startedAt: Date = .now) {
        self.name = name
        self.startedAt = startedAt
        self.notes = ""
    }

    var orderedEntries: [WorkoutEntry] { entries.sorted { $0.order < $1.order } }
    var isActive: Bool { endedAt == nil }
    var duration: TimeInterval { (endedAt ?? .now).timeIntervalSince(startedAt) }
}

/// One exercise inside a workout.
@Model
final class WorkoutEntry {
    var exerciseID: String
    var exerciseName: String
    var primaryMuscle: String?
    var order: Int
    var workout: Workout?
    @Relationship(deleteRule: .cascade, inverse: \SetLog.entry)
    var sets: [SetLog] = []

    init(exerciseID: String, exerciseName: String, primaryMuscle: String?, order: Int) {
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.primaryMuscle = primaryMuscle
        self.order = order
    }

    var orderedSets: [SetLog] { sets.sorted { $0.order < $1.order } }
    var completedSets: [SetLog] { orderedSets.filter(\.isCompleted) }
}

/// One set. Weight is always stored in kilograms; the UI converts.
@Model
final class SetLog {
    var order: Int
    var reps: Int
    var weightKg: Double
    var isCompleted: Bool
    var completedAt: Date?
    var entry: WorkoutEntry?

    init(order: Int, reps: Int = 0, weightKg: Double = 0, isCompleted: Bool = false) {
        self.order = order
        self.reps = reps
        self.weightKg = weightKg
        self.isCompleted = isCompleted
    }

    var volumeKg: Double { Double(reps) * weightKg }
}

enum AppSchema {
    static let models: [any PersistentModel.Type] = [
        Routine.self, RoutineItem.self, Workout.self, WorkoutEntry.self, SetLog.self,
    ]
}
