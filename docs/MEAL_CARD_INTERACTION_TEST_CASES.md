# Meal card UI tests

The executable XCUITests live in `MealDayUITests/MealDayUITests.swift`. The app seeds a deterministic meal list whenever it launches with `--ui-testing`.

Run all UI tests from the project root:

```sh
xcodebuild test \
  -project MealDay.xcodeproj \
  -scheme MealDay \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' \
  CODE_SIGNING_ALLOWED=NO
```

`testMealActionsAndPinnedListScrolling` keeps one app launch for the full flow. It checks that the first swipe stage opens Edit and saves a new meal name, the second swipe stage opens Delete and updates the total only after confirmation, then scrolls the meal list and verifies the title and calorie summary stay in place.
