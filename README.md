# OpenRep

An open-source iOS gym log built with SwiftUI. Browse 697 exercises, plan routines, log sets, reps
and weight as you train, and see your progress. Everything stays on your phone: no account, no
server, no paid services.

The exercise library comes from the [MoveKit Open Exercise Database](https://movekit-dev.github.io/exercise-database/)
(exercise metadata by [MoveKit](https://movekit.com), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).

> **Status: v0.1, early.** It builds with Xcode 16.4 and its unit tests pass on GitHub's macOS runner.
> A UI test also walks through the main screens in the iPhone 16 Pro simulator. It has not been tried on a
> real iPhone yet, so expect some rough edges.

## Screenshots

Taken in the iPhone 16 Pro simulator with sample workouts.

| <img src="docs/screenshots/library.png" width="240" alt="OpenRep: Exercise library"> | <img src="docs/screenshots/filters.png" width="240" alt="OpenRep: Filters"> | <img src="docs/screenshots/exercise-detail.png" width="240" alt="OpenRep: Exercise detail"> |
|:---:|:---:|:---:|
| Exercise library | Filters | Exercise detail |
| <img src="docs/screenshots/exercise-history.png" width="240" alt="OpenRep: Progress per exercise"> | <img src="docs/screenshots/routines.png" width="240" alt="OpenRep: Routines"> | <img src="docs/screenshots/live-workout.png" width="240" alt="OpenRep: Live workout with rest timer"> |
| Progress per exercise | Routines | Live workout with rest timer |
| <img src="docs/screenshots/history.png" width="240" alt="OpenRep: History and weekly volume"> | <img src="docs/screenshots/workout-detail.png" width="240" alt="OpenRep: Workout detail"> | <img src="docs/screenshots/settings.png" width="240" alt="OpenRep: Settings"> |
| History and weekly volume | Workout detail | Settings |

## Features

- **Exercise library:** search by name, alias, muscle or equipment. Filter by muscle (primary or
  secondary), equipment, movement pattern, difficulty, compound or isolation, one side at a time,
  and favourites.
- **Exercise detail:** primary and secondary muscles, equipment, movement, difficulty, force type,
  MET, a link to the movement on MoveKit, and your own history: best estimated 1-rep max,
  heaviest set and a progress chart.
- **Live workout:** add exercises, log weight and reps per set, tick sets done, see what you lifted
  last time, rest timer with haptic, running time, set count and volume. Sets are pre-filled from
  your last session.
- **Routines:** save the workouts you repeat (exercises, sets, reps) and start them with one tap,
  or save any finished workout as a routine.
- **History:** workouts grouped by month, weekly volume chart for the last 8 weeks, workout detail
  with notes.
- **Settings:** kg or lb, rest timer length, refresh the exercise list, credits, erase all data.

## Requirements

- A Mac with **Xcode 16 or later** (the project uses Xcode 16 folder syncing).
- iOS 17 or later on the device or simulator (SwiftData, Swift Charts).
- No Mac? Use a cloud Mac, or push the repo to GitHub and let `.github/workflows/ios.yml` build
  and test it on GitHub's free macOS runners (free for public repositories).

## Getting started

1. Open `OpenRep.xcodeproj` in Xcode.
2. Select the **OpenRep** target → **Signing & Capabilities** → pick your team (a free Apple ID works
   for running on your own phone). Change the bundle identifier `org.openrep.OpenRep` if Xcode asks.
3. Pick an iPhone simulator and press **Run**.

On first launch the app downloads the exercise list once (about 120 KB) and caches it, so it then
works offline.

### Optional: bundle the exercise list

To ship the list inside the app so it works offline from the very first launch:

```bash
./scripts/fetch-exercises.sh
```

This saves `OpenRep/Resources/exercises.json`. Xcode picks it up automatically.

### If the project won't open

`OpenRep.xcodeproj` needs Xcode 16+. As a fallback, install [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`) and run `xcodegen generate` to rebuild the project from `project.yml`.

### Tests

```bash
xcodebuild test -project OpenRep.xcodeproj -scheme OpenRep \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

Tests cover decoding the MoveKit JSON (including missing and null fields), search and filters,
unit conversion, 1-rep max estimates and the workout flow (finish, pre-fill from last time).

### Retake the screenshots

Run the **Screenshots** workflow from the repo's Actions tab, download its `screenshots` artifact and copy
the images the README uses to `docs/screenshots`. It runs the `OpenRepScreenshots` scheme, which starts a debug build with
`-demoData`: sample workouts kept in memory only, so nothing saved on the device is touched.

## Project layout

```
OpenRep/
  App/           App entry point and tab bar
  Catalog/       Exercise model, catalog loader (download, cache, bundle), filters
  Data/          SwiftData models (Routine, Workout, WorkoutEntry, SetLog), units, stats
  Shared/        App state, rest timer, workout actions, reusable views
  Features/      Library, Workout, Routines, History, Settings screens
  Resources/     Asset catalog (app icon, accent colour), optional exercises.json
OpenRepTests/    Unit tests
OpenRepUITests/  Walks through the screens and takes the screenshots
docs/            README screenshots
scripts/         fetch-exercises.sh
project.yml      XcodeGen fallback
```

Design choices:

- **SwiftUI + SwiftData + Swift Charts**, all Apple frameworks. No third-party dependencies.
- The exercise catalog is read-only, so it lives in memory as plain structs, not in SwiftData.
  Your workouts reference exercises by MoveKit `id` and also store the name, so history stays
  readable if the catalog changes.
- Weight is stored in kilograms and converted for display.
- Swift language mode is 5 for a smooth first build. The code is written to move to Swift 6 strict
  concurrency (`SWIFT_VERSION = 6.0`) once it builds.

## About the exercise data and media

The MoveKit catalog provides metadata only (names, aliases, muscles, equipment, movement
pattern, difficulty, mechanic, force type, MET). It has **no written instructions**, so the detail
screen links to each movement's page on MoveKit instead.

MoveKit's watermarked preview images and videos are **for development and evaluation only** and
are not covered by CC BY 4.0. OpenRep therefore never shows them in release builds. Debug builds
have an off-by-default switch in Settings → Developer. See [ATTRIBUTION.md](ATTRIBUTION.md).

## Roadmap ideas

- Supersets and drop sets, set types (warm-up, failure)
- Apple Health workout export, Live Activity for the rest timer
- Body-weight log and calorie estimate from MET
- Your own exercise photos and custom exercises
- iCloud sync via SwiftData + CloudKit
- Localisation (MoveKit publishes 13 languages)

## Contributing

Issues and pull requests are welcome. Please keep the app free of accounts, trackers and paid
services, and keep the MoveKit credit visible wherever exercise data is shown.

## Licence

OpenRep's code is under the [MIT licence](LICENSE). The exercise data is © MoveKit under
CC BY 4.0, see [ATTRIBUTION.md](ATTRIBUTION.md).
