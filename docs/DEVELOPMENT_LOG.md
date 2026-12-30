# Development Log

This log records user-visible features and the checks run for each development milestone.

## 2026-12-31 — Personal calorie goals

- Added manual daily calorie targets.
- Added an adult maintenance-calorie estimate using age, equation category, height, weight, and activity level.
- Kept profile settings in local app storage and added intake progress to the home screen.
- Build verification: iOS Simulator and generic iOS device builds passed.
- Automated tests: none run; the project has no test target.

## 2026-12-30 — Meal photo recognition and entry form

- Added camera and photo-library input to the meal form.
- Added on-device photo recognition with Foundation Models when available, plus bundled MobileNetV2 and Vision fallback paths.
- Added safeguards so older photo-analysis requests do not overwrite newer selections or manual edits.
- Redesigned the New Meal form to match the app's warm, green visual style.
- Build verification: iOS Simulator and generic iOS device builds passed.
- Automated tests: none run.

## 2026-12-30 — Initial MealDay app

- Added the SwiftUI meal log, meal categories, daily calorie total, and local meal/photo persistence.
- Added add, edit, and delete meal flows.
