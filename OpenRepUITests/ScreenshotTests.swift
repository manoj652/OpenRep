import XCTest

/// Walks through the main screens with sample data and saves a screenshot of each one.
/// Run with the "OpenRepScreenshots" scheme (see .github/workflows/screenshots.yml).
/// The exercise list is downloaded for real, so these tests need a network connection.
@MainActor
final class ScreenshotTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-demoData",
            "-weightUnit", "kg",
            "-restSeconds", "90",
            "-favoriteExerciseIDs", "(\"19\", \"223\")",
        ]
        app.launch()
    }

    func testLibrary() {
        search("barbell")
        capture("library")
    }

    func testFilters() {
        waitFor(app.navigationBars["Exercises"].buttons["Filters"]).tap()
        waitFor(app.staticTexts["Muscle"])
        app.navigationBars["Filters"].swipeUp()
        app.staticTexts["Muscle"].tap()
        waitFor(app.buttons["Back"]).tap()
        capture("filters")
    }

    func testExerciseDetail() {
        search("Barbell Bench Press")
        waitFor(app.staticTexts["Barbell Bench Press"]).tap()
        waitFor(app.buttons["Add to workout"])
        capture("exercise-detail")
        app.swipeUp()
        waitFor(app.staticTexts["Best estimated 1-rep max"])
        capture("exercise-history")
    }

    func testRoutinesAndLiveWorkout() {
        openTab("Workout")
        waitFor(app.staticTexts["Push day"])
        capture("routines")

        app.buttons["Start"].firstMatch.tap()
        waitFor(app.buttons["Mark set 1 done"].firstMatch).tap()
        waitFor(app.buttons["Mark set 2 done"].firstMatch).tap()
        waitFor(app.staticTexts["Rest"])
        capture("live-workout")

        // Not in the README; there to check the picker's colours.
        app.swipeUp()
        waitFor(app.buttons["Add exercises"]).tap()
        waitFor(app.navigationBars["Add exercises"])
        waitFor(app.cells.element(boundBy: 3), timeout: 60)
        capture("exercise-picker")
    }

    func testHistory() {
        openTab("History")
        waitFor(app.staticTexts["All time"])
        capture("history")
        app.staticTexts["Push day"].firstMatch.tap()
        waitFor(app.staticTexts["Duration"])
        capture("workout-detail")
    }

    func testSettings() {
        openTab("Settings")
        waitFor(app.navigationBars["Settings"])
        capture("settings")
    }

    // MARK: - Helpers

    private func openTab(_ name: String) {
        waitFor(app.tabBars.buttons[name]).tap()
    }

    private func search(_ text: String) {
        let field = waitFor(app.searchFields.firstMatch)
        // The first launch downloads the exercise list.
        waitFor(app.cells.element(boundBy: 3), timeout: 60)
        field.tap()
        field.typeText(text + "\n")
    }

    @discardableResult
    private func waitFor(
        _ element: XCUIElement, timeout: TimeInterval = 20, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element) did not appear", file: file, line: line)
        return element
    }

    private func capture(_ name: String) {
        // Let pushes, sheets and charts finish animating.
        Thread.sleep(forTimeInterval: 1.5)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
