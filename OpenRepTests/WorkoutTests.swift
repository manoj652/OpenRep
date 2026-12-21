import SwiftData
import XCTest
@testable import OpenRep

@MainActor
final class WorkoutTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(
            for: Schema(AppSchema.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    func testOneRepMaxEstimate() {
        XCTAssertEqual(WorkoutStats.estimatedOneRepMax(weightKg: 100, reps: 1), 100)
        XCTAssertEqual(WorkoutStats.estimatedOneRepMax(weightKg: 100, reps: 10), 100 * (1 + 10.0 / 30), accuracy: 0.001)
        XCTAssertEqual(WorkoutStats.estimatedOneRepMax(weightKg: 0, reps: 5), 0)
    }

    func testUnitConversionRoundTrips() {
        XCTAssertEqual(WeightUnit.lb.toKg(WeightUnit.lb.fromKg(80)), 80, accuracy: 0.0001)
        XCTAssertEqual(WeightUnit.kg.fromKg(42.5), 42.5)
        XCTAssertEqual(NumberField.parse("62,5"), 62.5)
        XCTAssertNil(NumberField.parse("abc"))
    }

    func testCountedUsesSingularForOne() {
        XCTAssertEqual(0.counted("set"), "0 sets")
        XCTAssertEqual(1.counted("set"), "1 set")
        XCTAssertEqual(2.counted("rep"), "2 reps")
    }

    func testFinishDropsUnfinishedSetsAndPrefillsNextTime() throws {
        let squat = PreviewData.exercises[0]
        let first = WorkoutActions.startWorkout(in: context)
        let entry = WorkoutActions.add(squat, to: first, in: context)
        XCTAssertEqual(entry.sets.count, 3)

        let sets = entry.orderedSets
        sets[0].weightKg = 60; sets[0].reps = 8; sets[0].isCompleted = true
        sets[1].weightKg = 70; sets[1].reps = 5; sets[1].isCompleted = true

        XCTAssertTrue(WorkoutActions.finish(first, in: context))
        XCTAssertNotNil(first.endedAt)
        XCTAssertEqual(WorkoutStats.completedSetCount(first), 2)
        XCTAssertEqual(WorkoutStats.volumeKg(first), 60 * 8 + 70 * 5, accuracy: 0.001)

        let second = WorkoutActions.startWorkout(in: context)
        let next = WorkoutActions.add(squat, to: second, in: context)
        XCTAssertEqual(next.orderedSets.map(\.weightKg), [60, 70])
        XCTAssertTrue(next.orderedSets.allSatisfy { !$0.isCompleted })
        XCTAssertEqual(WorkoutActions.activeWorkout(in: context)?.persistentModelID, second.persistentModelID)
    }

    func testFinishRefusesEmptyWorkout() {
        let workout = WorkoutActions.startWorkout(in: context)
        WorkoutActions.add(PreviewData.exercises[2], to: workout, in: context)
        XCTAssertFalse(WorkoutActions.finish(workout, in: context))
        XCTAssertNil(workout.endedAt)
    }

    func testWeeklyVolumeIncludesEmptyWeeks() {
        let weeks = WorkoutStats.weeklyVolume([], weeks: 8)
        XCTAssertEqual(weeks.count, 8)
        XCTAssertTrue(weeks.allSatisfy { $0.volumeKg == 0 })
    }
}
