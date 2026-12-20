# Fitora: Workout Planner & Strength Tracker

Fitora is a native iOS app for planning workout routines, logging sets during a
workout and tracking strength over time. Version 1.2 is on the App Store. All
data stays on the device: there is no account and no backend.

<p align="center">
  <img src="docs/screenshots/appstore-1.png" width="22%" />
  <img src="docs/screenshots/appstore-2.png" width="22%" />
  <img src="docs/screenshots/appstore-3.png" width="22%" />
  <img src="docs/screenshots/appstore-4.png" width="22%" />
</p>

After shipping v1.2, I audited the app and found data-loss bugs, wrong PRs and a
rest timer that drifted. Then I fixed them in six small stages, each with tests.
[What changed since v1.2](#what-changed-since-v12) covers it, and
[docs/KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md) has every issue with its evidence.
These fixes are on `main` and not yet in an App Store release.

## Features

- **Routines** split into days (for example Push / Pull / Legs). Sample programs
  for a full gym, dumbbells only, bodyweight and home setups. Copy, rename, and
  choose one active routine for Home.
- **Workout logging.** Weight and reps per set, tagged Warm Up, Working or
  Failure, with notes. Time-based exercises such as planks. A workout clock
  that keeps running in the background, and a rest timer that sends a
  notification when rest is over. A summary at the end with new personal
  records. A workout can be finished or discarded.
- **Exercise library** of 800+ exercises from
  [free-exercise-db](https://github.com/yuhonas/free-exercise-db) (with
  [wrkout/exercises.json](https://github.com/wrkout/exercises.json) as a
  fallback), with instructions, target muscles and images. Custom exercises.
- **Progress.** A strength chart per exercise (Swift Charts), estimated 1-rep
  max (Epley formula), automatic PR detection, a calendar log, and body weight
  and body-fat tracking. Metric and imperial units.
- **Tutorial.** An in-app walkthrough with spotlight tips, which can be replayed
  from Settings.

<p align="center">
  <img src="docs/screenshots/exercise-library.png" width="30%" />
  <img src="docs/screenshots/weight-progress.png" width="30%" />
</p>

## How it's built

Swift 5 and SwiftUI, MVVM, iOS 16+. No third-party dependencies.

```
FitoraApp                 creates the three long-lived objects and passes them down
 ├─ FitoraViewModel       app data (routines, history, profile, custom exercises)
 │   │                    and the workout in progress
 │   └─ FileStore         one versioned JSON file per collection
 ├─ RestTimer             rest countdown and its notification (environment object)
 └─ ExerciseCatalog       the exercise library, cached on disk (environment object)

Domain/                   pure rules with no state: PersonalRecords, SetCount, TutorialFlow
```

- **One view model, on purpose.** App data and the workout session are coupled:
  finishing a workout writes to history *and* back into the routine. Splitting
  them would add objects that reference each other without removing any
  coupling. What could stand alone was moved out: the rest timer, the exercise
  library and the pure rules. ([ADR 0002](docs/adr/0002-view-model-split.md))
- **Storage.** Each collection is a JSON file in Application Support, written
  atomically, inside a `{"schemaVersion": 3, "data": ...}` envelope. Older
  schemas are upgraded when they're read. A file that can't be decoded is
  copied to a backup before anything is saved over it, and a file that can't
  be read at all is not saved over. A one-time importer moves v1.2 users' data out
  of `UserDefaults`. ([ADR 0001](docs/adr/0001-persistence.md))
- **Time is stored as dates, not counters.** The workout clock is computed from
  the start date, and the rest timer from its end date, so neither drifts or
  stops in the background. Only the clock text and the timer label redraw each
  second, not the whole screen.
- **Exercise identity.** History, charts and PRs group by the name an exercise
  was added under (`baseName`), so renaming an exercise in a routine keeps its
  history. Chart points carry workout and exercise IDs, so editing one changes
  only that entry. ([ADR 0003](docs/adr/0003-exercise-identity.md))
- **Exercise library.** Downloaded once, cached on disk, refreshed weekly in
  the background. If a refresh fails, the cached copy stays.

## What changed since v1.2

The baseline is tagged `v1.2-baseline`.
[docs/ARCHITECTURE-before.md](docs/ARCHITECTURE-before.md) describes how it
was built.

| Stage | What it did | Issues |
|---|---|---|
| 0. Safety net | Test target, CI on every push, the audit and its docs | H8 |
| 1. Correctness | Logged workouts now record what you entered (they saved the values from when the workout started). A failed decode can no longer wipe saved data. Saves can't land out of order. PRs show on the summary. | C1, C2, C3, H1, H2, M1, M3 |
| 2. Persistence | `UserDefaults` blobs replaced by versioned files, with migration for existing users. Unit switches convert stored weights. UI state no longer saved in the data. | H3, M4, M7, L4 |
| 3. View model split | Rest timer and exercise library moved out. The timer no longer drifts. The library is no longer downloaded twice per launch with no cache. | H5, H6, H7 |
| 4. Stable identity | Renaming an exercise keeps its history. Editing one chart point no longer changes every set from that day. | H4, M2 |
| 5. Remaining issues | Discard a workout. Warm-up sets don't count for PRs. Unreadable files are never saved over. VoiceOver labels. | L1, L2, L3, M5, M6, M8 |

Each bug was reproduced first, then fixed, then covered by a regression test.
Some of the audit's claims turned out wrong or only partly right. Those are
marked "Revised" in KNOWN-ISSUES rather than "fixed".

## Tests and CI

88 unit tests (XCTest) cover workout logging, history, PRs, unit conversion,
persistence and migration, the rest timer and the exercise catalog. Saved-data
tests run against a real `FileStore` in a temporary folder. Migration tests
load JSON fixtures in the v1.2 and v2 formats.

GitHub Actions builds and tests every push on a macOS runner.
[`scripts/ci-test.sh`](scripts/ci-test.sh) runs the same steps locally:

```bash
scripts/ci-test.sh
```

## Getting started

Requires Xcode 26 or newer.

```bash
git clone https://github.com/ctrlbar/fitora.git
open fitora/Fitora.xcodeproj
```

Pick an iPhone simulator and press Run. The app needs no API keys. The exercise
library downloads from GitHub on first launch.

## Docs

- [KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md): every issue from the audit, with its
  evidence and fix
- [ARCHITECTURE-before.md](docs/ARCHITECTURE-before.md): how v1.2 was built
- [ADR 0001](docs/adr/0001-persistence.md): storage
- [ADR 0002](docs/adr/0002-view-model-split.md): how far to split the view model
- [ADR 0003](docs/adr/0003-exercise-identity.md): exercise identity in history

## Acknowledgements

Exercise data and images come from
[yuhonas/free-exercise-db](https://github.com/yuhonas/free-exercise-db) and
[wrkout/exercises.json](https://github.com/wrkout/exercises.json).
