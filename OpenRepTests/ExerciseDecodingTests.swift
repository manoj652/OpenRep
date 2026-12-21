import XCTest
@testable import OpenRep

final class ExerciseDecodingTests: XCTestCase {
    /// Mirrors the shape of MoveKit's exercises.json (hand-written sample, not copied data).
    private let sample = """
    {
      "count": 2,
      "source": "https://example.com/catalog.json",
      "license": {
        "name": "CC BY 4.0",
        "url": "https://creativecommons.org/licenses/by/4.0/",
        "attribution": "MoveKit, https://movekit.com",
        "note": "Data only."
      },
      "about": "Sample",
      "exercises": [
        {
          "id": 589,
          "slug": "sample-landing",
          "name": "Sample Landing",
          "aliases": ["Landing Drill"],
          "primaryMuscles": ["Quadriceps"],
          "secondaryMuscles": ["Glutes", "Calves"],
          "equipment": ["Bodyweight"],
          "implementsNeeded": null,
          "movementPattern": ["Plyometric"],
          "difficulty": "intermediate",
          "durationSeconds": 9.6,
          "packs": ["Home Pack"],
          "url": "https://movekit.com/exercises/sample-landing",
          "poster": "https://previews.movekit.com/exercises/sample-landing/poster-thumb.webp",
          "preview": "https://previews.movekit.com/exercises/sample-landing/video.mp4",
          "met": 7.5,
          "mechanic": "compound",
          "forceType": "push",
          "isUnilateral": true,
          "someFutureField": {"ignored": true}
        },
        {
          "id": "abc",
          "name": "Minimal Row",
          "mechanic": null
        }
      ]
    }
    """

    func testDecodesFullAndMinimalRecords() throws {
        let file = try JSONDecoder().decode(ExerciseCatalogFile.self, from: Data(sample.utf8))
        XCTAssertEqual(file.exercises.count, 2)
        XCTAssertEqual(file.license?.name, "CC BY 4.0")

        let full = file.exercises[0]
        XCTAssertEqual(full.id, "589")
        XCTAssertEqual(full.primaryMuscles, ["Quadriceps"])
        XCTAssertEqual(full.secondaryMuscles, ["Glutes", "Calves"])
        XCTAssertNil(full.implementsNeeded)
        XCTAssertEqual(full.met, 7.5)
        XCTAssertTrue(full.isUnilateral)
        XCTAssertEqual(full.url?.absoluteString, "https://movekit.com/exercises/sample-landing")

        let minimal = file.exercises[1]
        XCTAssertEqual(minimal.id, "abc")
        XCTAssertEqual(minimal.slug, "abc")
        XCTAssertTrue(minimal.equipment.isEmpty)
        XCTAssertNil(minimal.mechanic)
        XCTAssertFalse(minimal.isUnilateral)
    }

    func testSearchMatchesNameAliasMuscleAndEquipment() throws {
        let squat = PreviewData.exercises[0]
        XCTAssertTrue(squat.matches(search: "squat"))
        XCTAssertTrue(squat.matches(search: "QUAD"))
        XCTAssertTrue(squat.matches(search: "barbell"))
        XCTAssertTrue(squat.matches(search: "  "))
        XCTAssertFalse(squat.matches(search: "curl"))
        XCTAssertTrue(PreviewData.exercises[1].matches(search: "pull up"))
    }

    func testFilter() {
        let all = PreviewData.exercises
        var filter = ExerciseFilter()
        XCTAssertEqual(all.filter { filter.matches($0, favorites: []) }.count, 3)

        filter.muscles = ["Glutes"]
        XCTAssertEqual(all.filter { filter.matches($0, favorites: []) }.count, 0)
        filter.includeSecondaryMuscles = true
        XCTAssertEqual(all.filter { filter.matches($0, favorites: []) }.map(\.name), ["Barbell Squat"])

        filter = ExerciseFilter(mechanic: .isolation)
        XCTAssertEqual(all.filter { filter.matches($0, favorites: []) }.map(\.name), ["Dumbbell Curl"])

        filter = ExerciseFilter(favoritesOnly: true)
        XCTAssertEqual(all.filter { filter.matches($0, favorites: ["2"]) }.map(\.name), ["Pull-ups"])
        XCTAssertEqual(filter.activeCount, 1)
    }
}
