import Foundation
import SwiftData

/// Workout operations shared by several screens.
@MainActor
enum WorkoutActions {
    static func activeWorkout(in context: ModelContext) -> Workout? {
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate<Workout> { $0.endedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @discardableResult
    static func startWorkout(named name: String = "Workout", in context: ModelContext) -> Workout {
        let workout = Workout(name: name)
        context.insert(workout)
        return workout
    }

    /// Starts a workout from a routine, pre-filling weights from the last time each exercise was done.
    @discardableResult
    static func startWorkout(from routine: Routine, catalog: ExerciseCatalog, in context: ModelContext) -> Workout {
        let workout = startWorkout(named: routine.name, in: context)
        for item in routine.orderedItems {
            let entry = WorkoutEntry(
                exerciseID: item.exerciseID,
                exerciseName: item.exerciseName,
                primaryMuscle: catalog.exercise(id: item.exerciseID)?.primaryMuscles.first,
                order: workout.entries.count
            )
            context.insert(entry)
            entry.workout = workout
            let previous = previousSets(for: item.exerciseID, excluding: workout, in: context)
            for index in 0..<max(1, item.targetSets) {
                let weight = index < previous.count ? previous[index].weightKg : (previous.last?.weightKg ?? 0)
                let set = SetLog(order: index, reps: item.targetReps, weightKg: weight)
                context.insert(set)
                set.entry = entry
            }
        }
        return workout
    }

    /// Adds an exercise to a workout. Copies the sets from last time (not marked done), or adds 3 empty sets.
    @discardableResult
    static func add(_ exercise: Exercise, to workout: Workout, in context: ModelContext) -> WorkoutEntry {
        let entry = WorkoutEntry(
            exerciseID: exercise.id,
            exerciseName: exercise.name,
            primaryMuscle: exercise.primaryMuscles.first,
            order: (workout.entries.map(\.order).max() ?? -1) + 1
        )
        context.insert(entry)
        entry.workout = workout
        let previous = previousSets(for: exercise.id, excluding: workout, in: context)
        if previous.isEmpty {
            for index in 0..<3 { addSet(to: entry, order: index, in: context) }
        } else {
            for (index, old) in previous.enumerated() {
                let set = SetLog(order: index, reps: old.reps, weightKg: old.weightKg)
                context.insert(set)
                set.entry = entry
            }
        }
        return entry
    }

    /// Adds a set, copying weight and reps from the set before it.
    @discardableResult
    static func addSet(to entry: WorkoutEntry, order: Int? = nil, in context: ModelContext) -> SetLog {
        let last = entry.orderedSets.last
        let set = SetLog(
            order: order ?? ((last?.order ?? -1) + 1),
            reps: last?.reps ?? 0,
            weightKg: last?.weightKg ?? 0
        )
        context.insert(set)
        set.entry = entry
        return set
    }

    static func delete(_ set: SetLog, in context: ModelContext) {
        let entry = set.entry
        context.delete(set)
        if let entry { renumber(entry.orderedSets.filter { $0 !== set }) }
    }

    static func remove(_ entry: WorkoutEntry, in context: ModelContext) {
        let workout = entry.workout
        context.delete(entry)
        if let workout {
            for (index, other) in workout.orderedEntries.filter({ $0 !== entry }).enumerated() {
                other.order = index
            }
        }
    }

    /// Completed sets from the most recent finished workout that included this exercise.
    static func previousSets(for exerciseID: String, excluding workout: Workout?, in context: ModelContext) -> [SetLog] {
        let id = exerciseID
        let descriptor = FetchDescriptor<WorkoutEntry>(predicate: #Predicate<WorkoutEntry> { $0.exerciseID == id })
        let entries = (try? context.fetch(descriptor)) ?? []
        let latest = entries
            .filter { entry in
                guard let owner = entry.workout, owner.endedAt != nil else { return false }
                if let workout, owner === workout { return false }
                return !entry.completedSets.isEmpty
            }
            .max { ($0.workout?.startedAt ?? .distantPast) < ($1.workout?.startedAt ?? .distantPast) }
        return latest?.completedSets ?? []
    }

    /// Ends the workout, dropping sets that were never ticked and exercises left with no sets.
    /// Returns false (and changes nothing) if no set was completed.
    @discardableResult
    static func finish(_ workout: Workout, in context: ModelContext) -> Bool {
        guard WorkoutStats.completedSetCount(workout) > 0 else { return false }
        for entry in workout.entries {
            let unfinished = entry.sets.filter { !$0.isCompleted }
            unfinished.forEach { context.delete($0) }
            let remaining = entry.sets.filter(\.isCompleted)
            if remaining.isEmpty {
                context.delete(entry)
            } else {
                renumber(remaining.sorted { $0.order < $1.order })
            }
        }
        workout.endedAt = .now
        try? context.save()
        return true
    }

    static func discard(_ workout: Workout, in context: ModelContext) {
        context.delete(workout)
        try? context.save()
    }

    /// Saves a finished workout as a routine: same exercises, same number of sets, most common reps.
    @discardableResult
    static func saveAsRoutine(_ workout: Workout, in context: ModelContext) -> Routine {
        let routine = Routine(name: workout.name)
        context.insert(routine)
        for (index, entry) in workout.orderedEntries.enumerated() {
            let reps = entry.completedSets.map(\.reps)
            let common = Dictionary(grouping: reps, by: { $0 }).max { $0.value.count < $1.value.count }?.key ?? 10
            let item = RoutineItem(
                exerciseID: entry.exerciseID,
                exerciseName: entry.exerciseName,
                order: index,
                targetSets: max(1, entry.completedSets.count),
                targetReps: max(1, common)
            )
            context.insert(item)
            item.routine = routine
        }
        return routine
    }

    private static func renumber(_ sets: [SetLog]) {
        for (index, set) in sets.enumerated() { set.order = index }
    }
}
