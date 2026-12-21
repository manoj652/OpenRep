import Foundation

struct WeekVolume: Identifiable, Hashable {
    let weekStart: Date
    let volumeKg: Double
    let workouts: Int
    var id: Date { weekStart }
}

enum WorkoutStats {
    /// Epley estimate. Returns 0 when there is nothing to estimate.
    static func estimatedOneRepMax(weightKg: Double, reps: Int) -> Double {
        guard weightKg > 0, reps > 0 else { return 0 }
        if reps == 1 { return weightKg }
        return weightKg * (1 + Double(reps) / 30)
    }

    static func volumeKg(_ workout: Workout) -> Double {
        workout.entries.reduce(0) { total, entry in
            total + entry.completedSets.reduce(0) { $0 + $1.volumeKg }
        }
    }

    static func completedSetCount(_ workout: Workout) -> Int {
        workout.entries.reduce(0) { $0 + $1.completedSets.count }
    }

    static func bestEstimatedOneRepMax(_ entry: WorkoutEntry) -> Double {
        entry.completedSets.map { estimatedOneRepMax(weightKg: $0.weightKg, reps: $0.reps) }.max() ?? 0
    }

    /// Volume per calendar week for the last `weeks` weeks, oldest first, including empty weeks.
    static func weeklyVolume(
        _ workouts: [Workout],
        weeks: Int = 8,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [WeekVolume] {
        guard weeks > 0, let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        let starts = (0..<weeks).reversed().compactMap {
            calendar.date(byAdding: .weekOfYear, value: -$0, to: thisWeek)
        }
        var volume: [Date: Double] = [:]
        var count: [Date: Int] = [:]
        for workout in workouts {
            guard let start = calendar.dateInterval(of: .weekOfYear, for: workout.startedAt)?.start else { continue }
            volume[start, default: 0] += volumeKg(workout)
            count[start, default: 0] += 1
        }
        return starts.map { WeekVolume(weekStart: $0, volumeKg: volume[$0] ?? 0, workouts: count[$0] ?? 0) }
    }
}
