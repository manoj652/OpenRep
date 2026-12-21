import Foundation
import SwiftData

/// Sample workouts for screenshots and UI tests. Launch a debug build with `-demoData` to use them.
///
/// Demo launches keep everything in memory, so they never touch workouts saved on the device.
/// In release builds `isRequested` is always false.
@MainActor
enum DemoData {
    static var isRequested: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-demoData")
        #else
        false
        #endif
    }

    private struct Lift {
        let id: String
        let name: String
        let muscle: String
        /// Working weight in the most recent session; earlier sessions are lighter.
        let weightKg: Double
        let weeklyGainKg: Double
        let reps: Int
    }

    private static let push = [
        Lift(id: "19", name: "Barbell Bench Press", muscle: "Chest", weightKg: 80, weeklyGainKg: 2.5, reps: 6),
        Lift(id: "30", name: "Barbell Overhead Press", muscle: "Shoulders", weightKg: 47.5, weeklyGainKg: 1.25, reps: 8),
        Lift(id: "114", name: "Dumbbell Lateral Raise", muscle: "Shoulders", weightKg: 10, weeklyGainKg: 0, reps: 12),
    ]
    private static let pull = [
        Lift(id: "20", name: "Barbell Bent Over Row", muscle: "Back", weightKg: 70, weeklyGainKg: 2.5, reps: 8),
        Lift(id: "303", name: "Lat Pulldown", muscle: "Back", weightKg: 60, weeklyGainKg: 1.25, reps: 10),
        Lift(id: "23", name: "Barbell Curl", muscle: "Biceps", weightKg: 30, weeklyGainKg: 0, reps: 10),
    ]
    private static let legs = [
        Lift(id: "184", name: "Machine Leg Press", muscle: "Glutes", weightKg: 140, weeklyGainKg: 5, reps: 10),
        Lift(id: "223", name: "Barbell Romanian Deadlift", muscle: "Hamstrings", weightKg: 90, weeklyGainKg: 2.5, reps: 8),
    ]

    static func insert(into context: ModelContext, now: Date = .now) {
        let plans = [("Push day", push), ("Pull day", pull), ("Leg day", legs)]

        for (offset, plan) in plans.enumerated() {
            // Routines are listed newest first, so this keeps push, pull, legs in order.
            let routine = Routine(name: plan.0, createdAt: now.addingTimeInterval(TimeInterval(-offset)))
            context.insert(routine)
            for (order, lift) in plan.1.enumerated() {
                let item = RoutineItem(
                    exerciseID: lift.id, exerciseName: lift.name, order: order, targetSets: 3, targetReps: lift.reps
                )
                context.insert(item)
                item.routine = routine
            }
        }

        for week in 0..<8 {
            for (offset, plan) in plans.enumerated() where !(week == 4 && offset == 2) {
                let daysAgo = week * 7 + offset * 2 + 1
                guard
                    let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: now),
                    let start = Calendar.current.date(bySettingHour: 18, minute: 10, second: 0, of: day)
                else { continue }
                addWorkout(named: plan.0, lifts: plan.1, weeksAgo: week, start: start, to: context)
            }
        }
        try? context.save()
    }

    private static func addWorkout(
        named name: String, lifts: [Lift], weeksAgo: Int, start: Date, to context: ModelContext
    ) {
        let workout = Workout(name: name, startedAt: start)
        workout.endedAt = start.addingTimeInterval(TimeInterval(3_300 - weeksAgo * 90))
        context.insert(workout)
        for (order, lift) in lifts.enumerated() {
            let entry = WorkoutEntry(
                exerciseID: lift.id, exerciseName: lift.name, primaryMuscle: lift.muscle, order: order
            )
            context.insert(entry)
            entry.workout = workout
            for index in 0..<3 {
                let set = SetLog(
                    order: index,
                    reps: lift.reps - (index == 2 ? 1 : 0),
                    weightKg: lift.weightKg - Double(weeksAgo) * lift.weeklyGainKg,
                    isCompleted: true
                )
                set.completedAt = start.addingTimeInterval(TimeInterval((order * 3 + index + 1) * 300))
                context.insert(set)
                set.entry = entry
            }
        }
    }
}
