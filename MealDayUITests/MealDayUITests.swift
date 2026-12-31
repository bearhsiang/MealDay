import XCTest

final class MealDayUITests: XCTestCase {
    private let breakfastID = "10000000-0000-0000-0000-000000000001"
    private let lunchID = "10000000-0000-0000-0000-000000000002"

    @MainActor
    func testMealActionsAndPinnedListScrolling() throws {
        let app = launchMealDay()
        let breakfast = app.staticTexts["Test Breakfast"]
        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))

        let breakfastCard = app.otherElements.matching(identifier: "meal-card-\(breakfastID)").firstMatch
        breakfastCard.swipeLeft()

        let editButton = app.buttons["meal-action-edit-\(breakfastID)"]
        XCTAssertTrue(editButton.waitForExistence(timeout: 3))
        editButton.tap()

        let nameField = app.textFields["Meal name"]
        let caloriesField = app.textFields["Calories"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3))
        XCTAssertEqual(nameField.value as? String, "Test Breakfast")
        XCTAssertEqual(caloriesField.value as? String, "350")

        nameField.tap()
        let deleteKeys = String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Test Breakfast".count)
        nameField.typeText(deleteKeys + "Edited Breakfast")
        app.buttons["Save"].tap()

        XCTAssertTrue(app.staticTexts["Edited Breakfast"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["daily-calorie-total"].label, "3,330")

        let lunch = app.staticTexts["Test Lunch"]
        XCTAssertTrue(lunch.waitForExistence(timeout: 3))
        let lunchCard = app.otherElements.matching(identifier: "meal-card-\(lunchID)").firstMatch
        lunchCard.swipeLeft()
        XCTAssertTrue(app.buttons["meal-action-edit-\(lunchID)"].waitForExistence(timeout: 3))
        lunchCard.swipeLeft()

        let deleteButton = app.buttons["meal-action-delete-\(lunchID)"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 3))
        deleteButton.tap()

        let confirmation = app.alerts["Delete this meal?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Delete"].tap()

        XCTAssertFalse(app.staticTexts["Test Lunch"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.staticTexts["daily-calorie-total"].label, "2,730")

        let title = app.staticTexts["Your food day"]
        let total = app.staticTexts["daily-calorie-total"]
        let list = app.scrollViews["meal-list"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))

        let titleY = title.frame.minY
        let totalY = total.frame.minY
        list.swipeUp()

        XCTAssertEqual(title.frame.minY, titleY, accuracy: 1)
        XCTAssertEqual(total.frame.minY, totalY, accuracy: 1)
        XCTAssertTrue(app.staticTexts["Test Drink Two"].waitForExistence(timeout: 3))
    }

    @MainActor
    private func launchMealDay() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments.append("--ui-testing")
        app.launch()
        return app
    }
}
