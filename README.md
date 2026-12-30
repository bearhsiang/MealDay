# MealDay

MealDay is a SwiftUI iOS app for keeping a lightweight daily meal and calorie log.

## Features

- Log meals by name, category, calories, and optional photo.
- Add photos from the camera or photo library.
- Get an approximate meal name and calorie suggestion from a photo when a supported on-device model is available.
- Set a daily calorie target manually or estimate adult maintenance calories from a local profile.
- See daily intake and progress toward the selected target.

## Requirements

- macOS with a compatible Xcode installation
- iOS 17 or later deployment target
- Swift and SwiftUI from the selected Xcode toolchain

The project scheme is `MealDay`.

## Build

Open `MealDay.xcodeproj` in Xcode and choose an iOS Simulator or connected iPhone. To build from Terminal without code signing:

```sh
xcodebuild \
  -project MealDay.xcodeproj \
  -scheme MealDay \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

There is no automated test target yet.

## Calorie goals

You can enter a daily target directly, or select the profile estimate and provide age, equation category, height, weight, and activity level. The automatic estimate uses Health Canada's adult Estimated Energy Requirement equations to estimate maintenance calories. It is available for ages 19 and older and is not a weight-loss or weight-gain prescription. All estimates are approximate and can be changed manually.

## Photo recognition

On supported iOS versions and devices, MealDay can use Apple's on-device Foundation Models. The app also bundles a MobileNetV2 Core ML model and uses Vision classification as a fallback on physical devices. The Simulator uses CPU-only Core ML for the bundled model; model availability can still vary by runtime. Photo labels and calorie values are suggestions, so review the meal and portion before saving.

## Data and privacy

Meal records, photos, and calorie-goal settings are stored in the app's local Documents directory. The current app does not send this information to a server.

## Project layout

- `ContentView.swift` — daily meal list and calorie progress
- `AddMealView.swift` — add/edit meal form and photo input
- `Meal.swift` — meal model and local persistence
- `MealPhotoAnalyzer.swift` — photo classification and calorie suggestions
- `CalorieGoal.swift` — calorie-goal models and maintenance estimate
- `CalorieGoalSettingsView.swift` — manual target and profile settings UI
- `MobileNetV2Int8LUT.mlmodel` — bundled image classification model
- `docs/DEVELOPMENT_LOG.md` — development history

## Development log

See [docs/DEVELOPMENT_LOG.md](docs/DEVELOPMENT_LOG.md) for the project history and verification notes.
