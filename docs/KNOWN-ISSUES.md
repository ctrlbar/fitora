# Known issues in Fitora v1.2

These issues came out of an engineering audit of v1.2 (git tag
`v1.2-baseline`). How the app is built is described in
[ARCHITECTURE-before.md](ARCHITECTURE-before.md). Storage decisions made while
fixing them are in [adr/0001-persistence.md](adr/0001-persistence.md).

Each issue keeps its ID even if its priority changes, so references stay valid.

**Status**
- **Confirmed**: reproduced in the running app, with evidence below.
- **Code-traced**: found by reading and tracing the code, not yet reproduced.
- **Revised**: an earlier claim turned out to be partly wrong. The correction is noted.
- **Fixed**: fixed on a branch, with a regression test. Not yet in an App Store release.

**Priority**
- **Critical**: corrupts or loses user data during normal use.
- **High**: a wrong result users will notice, or a structural problem that blocks fixing others.
- **Medium**: a real defect in a less common path.
- **Low**: cleanup.

## Overview

| ID | Priority | Status | Issue |
|---|---|---|---|
| C1 | Critical | **Fixed** (Stage 1) | A logged workout records the values from when it started, not what the user entered |
| C2 | Critical | **Fixed** (Stage 1) | A failed decode silently replaces saved data with an empty list, then overwrites it |
| C3 | Critical | **Fixed** (Stage 1) | Saves run on a concurrent queue and can finish out of order |
| H1 | High | **Fixed** (Stage 1) | Detected PRs are cleared before the summary screen shows them |
| H2 | Medium | **Fixed** (Stage 1) | Sample routines get new IDs on every regeneration, and notes are cleared on every launch |
| H3 | High | **Fixed** (Stage 2) | Switching units relabels stored weights without converting them |
| H4 | High | **Fixed** (Stage 4) | History matches exercises and routines by name, so renaming splits history |
| H5 | High | **Addressed** (Stage 3) | One 1,036-line view model owned everything. Timer, catalog and pure rules split out; data + session stay together (ADR 0002) |
| H6 | High | **Fixed** (Stage 3) | The rest timer drifts while scrolling, ignores +/-5 s changes, and restarts at 0 |
| H7 | High | **Fixed** (Stage 3) | The exercise catalog is fully re-downloaded (hundreds of requests), twice, with no cache |
| H8 | High | **Addressed** (Stages 0-5) | No tests at the baseline. Now 88 tests, run by CI on every push |
| M1 | Medium | **Fixed** (Stage 1) | Deleting a routine mid-workout makes Finish silently discard the workout |
| M2 | Medium | **Fixed** (Stage 4) | Editing one chart point overwrites every set of every workout that day |
| M3 | Medium | **Fixed** (Stage 1) | Finishing a workout can replace a manual entry for the same routine and day |
| M4 | Medium | **Fixed** (Stage 2) | UI state (`isExpanded`, `isCompleted`) is persisted inside domain models |
| M5 | Medium | **Fixed, revised** (Stage 5) | PR rule counts warm-up and unfinished sets and ignores reps. Only the warm-up part held up |
| M6 | Medium | **Fixed** (Stage 5) | Errors are swallowed by `try?`. Debug `print` calls ship in release builds |
| M7 | Medium | **Fixed** (Stage 2) | Session recovery partly relies on `willTerminate`, which iOS often doesn't send |
| M8 | Medium | **Fixed** (Stage 5) | No accessibility labels. Icon-only buttons are unlabeled for VoiceOver |
| L1 | Low | **Fixed** (Stage 5) | The summary counts sets with no weight as performed ("3 sets") |
| L2 | Low | **Fixed** (Stages 1, 5) | Dead code: `syncExerciseToHistory` and `logWorkout` (Stage 1), `heightUnit` (Stage 5). The view model has no unused members left |
| L3 | Low | **Fixed** (Stage 5) | No way to cancel a workout: `cancelWorkout()` is never called from the UI |
| L4 | Low | **Fixed** (Stage 2) | Starting a workout marks its routine as active in memory only; after a relaunch Home shows no active routine |

---

## C1: Logged workout does not match what the user entered

**Status:** Fixed on branch `stage-1/correctness`. First confirmed on 2026-12-19, iPhone 18 Pro simulator, iOS 27.3, Debug build of `v1.2-baseline`.

**What happens.** During a workout, the set fields edit the routine *template*.
`finishWorkout` saves `activeDay`, a copy of the day taken when the workout
started. History therefore records the template's values from the moment you
tapped Start. Your entries show up only as next session's pre-filled values.

**Code**
- `Views/RoutineDetailView.swift:248-252`: the exercise binding's setter calls `updateExercise`, which writes into `routines[...]`.
- `ViewModels/FitoraViewModel.swift:428-432`: `startWorkout` copies the day into `activeDay`.
- `ViewModels/FitoraViewModel.swift:456-462`: `finishWorkout` logs `activeDay.exercises`.

**Steps to reproduce**
1. Fresh install. Skip onboarding and the tutorial.
2. Home → Sample Routines → Full Body → Full Body → **Add to My Routines**.
3. Home → My Full Body → Full Body → **Start Routine**.
4. Expand Barbell Squat and enter **100** kg in set 1. Tap **Finish Exercise**, then **Finish Routine**.
5. Start the same day again. Set 1 is now pre-filled with 100. Change it to **110**, finish the exercise and the routine.
6. Read the saved history (see "Reading saved data" below).

**Observed**

| Workout | Entered (set 1) | Saved in history |
|---|---|---|
| 1 | 100 kg × 6 | no weight × 6 |
| 2 | 110 kg × 6 | 100 kg × 6 |
| 3 | 110 kg × 6 (unchanged) | 110 kg × 6 |

**Expected:** history records exactly what was entered during that workout.

**Impact:** every logged workout is one session behind. Charts and PR detection
are computed from wrong data.

<p>
  <img src="images/c1-typed-100.png" width="30%" alt="Workout 1: 100 kg entered for set 1" />
  <img src="images/c1-typed-110.png" width="30%" alt="Workout 2: 110 kg entered for set 1" />
</p>

*Left: workout 1, 100 kg entered (saved with no weight). Right: workout 2, 110 kg entered (saved as 100 kg).*

**Fix (Stage 1, change 1.1).** `finishWorkout` now logs the routine's current
day, which holds the values entered during the workout, instead of the
`activeDay` snapshot. `startWorkout` also clears that day's checkmarks, so a
stale check from a lost session can't be logged. This also fixes a related
case: exercises added during a workout were never logged.

**Regression tests:** `FitoraTests/WorkoutLoggingTests.swift`
- `testFinishedWorkoutRecordsWeightEnteredDuringWorkout`
- `testExerciseAddedDuringWorkoutIsRecorded`

Both failed before the fix (logged 100 instead of 110; Lunge missing) and pass
after it. They also passed 5 repeated runs.

**Verified manually:** entering 120 now saves 120. The routine still pre-fills
last session's values. A workout restored after a force-quit saves the value
entered before the quit (125).

**Design debt, resolved in Stage 2:** the Stage 1 fix kept two live copies (the
screen edited the template; the session was a snapshot). Stage 2 made the session
the only copy edited during a workout, and the template is updated from it on
Finish. The regression tests checked behavior, not internals, so they carried
over (only the helper that checks exercises off changed, to match the screen's
single completion path). See ADR 0001, decision 5.

---

## H1: Detected PRs are never shown

**Status:** Confirmed on 2026-12-19, same setup as C1.

**What happens.** `finishWorkout` computes PRs and stores them in
`lastPRRecords`, then calls `resetWorkoutState()` in the same function, which
sets `lastPRRecords = []`. The summary sheet only reads it afterward, so it is
always empty.

**Code**
- `ViewModels/FitoraViewModel.swift:498`: `lastPRRecords = prExercises`
- `ViewModels/FitoraViewModel.swift:535`: `resetWorkoutState()`
- `ViewModels/FitoraViewModel.swift:567`: `lastPRRecords = []`
- `Views/WorkoutSummaryView.swift:87`: the summary's PR section reads `lastPRRecords`

**Steps to reproduce.** Continue from the C1 steps. Start the routine a third
time with set 1 pre-filled at 110 kg, check the exercise off without changes,
and finish. 110 kg beats the previous best of 100 kg.

**Observed:** the app's console prints `✅ Total PRs detected: 1`. The
summary shows no PR section.

**Expected:** the summary lists Barbell Squat: 110 kg (+10 kg).

<img src="images/h1-summary-no-pr.png" width="30%" alt="Workout summary with no PR section" />

**Fix (Stage 1).** `resetWorkoutState()` no longer clears `lastPRRecords`;
`startWorkout()` clears them instead, so they live exactly as long as the
summary of the workout that produced them. A smaller change than the one first
planned (returning workout + PRs as one value); that cleaner shape comes with
the Stage 3 view-model split.

**Regression tests:** `FitoraTests/PersonalRecordTests.swift`. Verified in the
simulator: a 130 kg squat after 125 kg shows the PR on the summary.

<img src="images/h1-summary-pr-fixed.png" width="30%" alt="Workout summary showing the squat PR" />

---

## H2: Sample routine IDs and notes (revised)

**Original claim:** workout input is written into sample templates, which could
make the sample-program migration check (`FitoraViewModel.swift:876-893`) fire
on every launch.

**Correction:** a workout can't be started on a sample routine. **Start Routine**
only appears on custom routines (`RoutineDetailView.swift:294`), so users copy a
sample first. Workout input never reaches sample templates. Priority lowered
from High to Medium.

**Still true**
- `ExerciseData.sampleRoutines` (`Data/ExerciseData.swift:4`) is a computed
  property, so each regeneration creates new UUIDs. A saved active-routine ID
  that points at a sample stops matching after a regeneration.
- `clearSampleNotes()` runs on every launch (`FitoraViewModel.swift:815`).

**Fix (Stage 1).** Every sample ID is now derived from the routine name and
position (a SHA-256-based UUID), so regenerating samples yields the same IDs.
This also fixed a hidden problem the new tests found: sets copied from shared
arrays had duplicate IDs (142 unique out of 196). The launch-time chain of
one-off migration checks is replaced by one rule: refresh when the sample
version changes or stored sample IDs differ from the bundled ones. Old installs
are migrated once, and a saved active routine that pointed at an old sample is
moved to its replacement. Sample notes are no longer wiped on every launch.

**Regression tests:** `FitoraTests/SampleRoutineTests.swift`. Verified by
upgrading the simulator's existing data: samples got the new IDs; the custom
routine and all history entries were kept.

---

## Reading saved data

To check what the app actually persisted, read its UserDefaults on the simulator:

```bash
D=$(xcrun simctl get_app_container booted testX.Fitora data)
xcrun simctl spawn booted defaults export "$D/Library/Preferences/testX.Fitora" /tmp/fitora.plist
plutil -extract workout_history raw -o - /tmp/fitora.plist | base64 -d | python3 -m json.tool
```

Read it through `defaults export`, not by opening the `.plist` file directly.
UserDefaults writes to disk lazily, so the file can lag a few seconds behind
what the app has saved.

## Stage 1 fixes for code-traced issues

These were fixed test-first: each test below failed on the old code.

**C3: out-of-order and late saves.** Saves were dispatched to a concurrent
background queue. Now one `persist()` helper encodes and writes synchronously on
the main actor (the data is small). Once `UserDefaults.set` returns, the value
survives the app being killed. Tests: `PersistenceTests` (rapid edits keep the
last value; history is stored as soon as Finish returns; data survives a
relaunch). Before the fix, even the relaunch test failed, because the saves had
not landed yet. Also removes the two Swift 6 isolation warnings.

**C2: failed decode overwrote data.** `try?` turned a decode failure into an
empty list that the next save wrote over the original. Now `loadStored()` logs
the error and copies the original bytes to `<key>.unreadable-backup` before
falling back. Tests: `PersistenceTests` (unreadable history and routines are
backed up; readable data creates no backup).

**M1: deleting a routine mid-workout discarded the workout.** Deleting the
active routine now first copies its current day into the session and remembers
the routine name, so Finish still logs it. The Stage 1 gap (app killed before
Finish lost the workout) was closed in Stage 2: the saved session now carries its
routine's name, so it is restored without the routine. Tests:
`WorkoutHistoryTests`.

**M3: Finish replaced other history entries.** Finish replaced a same-day entry
with no duration (which is exactly what the Log tab's manual entries are) and
any matching entry from the last 10 seconds. Both rules were meant for
duplicates from a sync path that never ran. Finish now always appends, and the
dead sync code is removed. The new tests also showed the 10-second rule deleted
a real workout if two were finished within 10 seconds. Tests:
`WorkoutHistoryTests`.

---

## Stage 2 fixes

**H3: switching units relabeled weights.** Switching kg/lbs now converts every
stored weight (templates, history, custom exercises, the workout in progress,
body weight, goal, weight log), rounded to 0.01. Time-based exercises keep their
seconds. Why this instead of storing kg: ADR 0001, decision 6. Tests:
`UnitConversionTests`.

**M4: view state saved in models.** `isExpanded` is now `@State` in the exercise
card and no longer saved; old data that has it still decodes. `isCompleted`
stays, because it is real session state; templates are saved with it cleared.

**M7: recovery relied on `willTerminate`.** The session is now saved on every
change during a workout (each value edit, check, add or reorder), so a kill at
any point keeps the latest state. Test: `WorkoutSessionTests`.

**L4: active routine not saved.** Starting a routine saves it as the active
routine. Verified in the simulator: it's in `app-state.json` mid-workout.

**Also found while redesigning the session:** finish logged whichever routine
was *selected on Home*, so changing the active routine mid-workout logged the
workout under the wrong routine. The session now records its own routine. Test:
`WorkoutSessionTests.testChangingActiveRoutineMidWorkoutLogsTheWorkoutsRoutine`.

**Upgrade check (simulator, 2026-12-19):** a device with pre-Stage-2 data in
UserDefaults (6 workouts, 5 routines, metric profile) launched the new build.
All of it was in the new files, schema version 2, with no backups needed. A
workout then saved 135 kg to the session while the template kept 130 until
Finish; after Finish, history and the template both had 135, and the summary
showed the PR.

---

## Stage 3 fixes

**H6: rest timer.** The timer stored a countdown and subtracted 1 per tick, in
a run-loop mode that pauses while scrolling. Now `RestTimer` stores when the
rest ends and computes what's left, so late ticks can't make it drift; its
ticker also runs while scrolling. +/-5 s while running moves the end time and
the notification. After a rest, Start uses the chosen length (it used to start
at 0). Tests: `RestTimerTests`. Simulator: 15 s +5 counted down from 20, then
showed 00:15 ready for the next rest.

**H7: exercise catalog.** One `ExerciseCatalog`, shared by the Exercises tab and
the Add Exercise sheet, cached in Caches/Fitora and refreshed weekly. The
per-exercise requests to the second source run 8 at a time instead of all at
once. Tests: `ExerciseCatalogTests`. Simulator: first download about 20 s;
after a relaunch, both screens listed exercises at once with no download.

**H5: the view model.** The rest timer, the clock, the catalog, PR rules and
tutorial navigation moved out (ADR 0002 explains what moved and what stayed).
The clock and rest timer no longer redraw every tab once a second.

**Noticed, not fixed:** `deleteHistoryItem` finds workouts by exact date, and
`updateHistoryItem` changes every workout on the same day (M2). Fixed in
Stage 4.

---

## Stage 4 fixes

**H4: renaming split history.** Exercises now keep `baseName`, the name they
were added under; a rename changes only the shown name. History, the
progress chart and PRs group by `baseName`. Why this and not IDs: ADR 0003.
Tests: `StableHistoryTests`. Simulator: after renaming Barbell Squat to "High
Bar Squat" mid-workout and finishing, the workout showed on the catalog's
Barbell Squat chart with the six before it.

**M2: chart edits hit every workout that day.** Chart points carry the IDs of
their workout and exercise entry. Editing one changes that workout's date and
heaviest set only; deleting removes only that entry. Simulator: editing the
newest point to 137.5 changed that one set; the other seven workouts kept
their weights.

**Also fixed:**
- The history list and edit sheet cut weights to whole numbers, so saving the
  sheet unchanged dropped decimals from unit conversion.
- The chart was keyed by date, which broke with two workouts on one date.
- The workout clock wrapped onto two lines past 99 minutes; it now shows hours.

**Upgrade check (simulator, 2026-12-20):** the Stage 3 app's schema-2 files,
including a workout in progress, loaded unchanged with no backups. Each file
became schema 3 at its next save.

---

## Stage 5 fixes

**L3: no way to cancel a workout.** During a workout the routine screen has
Discard Workout, with a confirmation. Nothing is logged and the routine keeps
its values from before the workout. Tests: `CancelWorkoutTests`. Simulator:
after discarding, the workout bar and the saved session were gone and history
was unchanged.

**M5: PR rule (revised).** Warm-up sets no longer count for PRs or the
progress chart. The other two claims didn't hold up. Sets have no done state
of their own: whole exercises are checked off, and PRs already required that.
Reps are left out on purpose, because PRs compare the number the chart plots
and an estimated 1-rep max would disagree with it.

**L1: summary set count.** If any set of an exercise has a weight, only
weighted sets count; bodyweight exercises (no weights at all) count every
set. "1 set" instead of "1 sets".

**M6: swallowed errors.** The serious case was in `FileStore.load`: a file that
exists but can't be read (for example while iOS file protection keeps it
locked after a restart) was treated as missing. The app then started empty
and its next save replaced the real data. A test reproduced it; such a file is
now logged and saves to it are refused for the session. The other swallowed
errors are logged. The last debug prints were removed in Stage 3.

**M8: accessibility.** 22 icon-only buttons have labels (VoiceOver read symbol
names such as "Remove" for the rest timer's -5 s). The exercise checkbox and
the rest timer say their state. The exercise card is read as one element, so
its checkbox and menu are offered as VoiceOver actions (Mark Done, Rename,
Delete). Checked with the simulator's accessibility readout; the card's
actions aren't listed there and still need a pass with VoiceOver on.

---

## Issues found by code tracing only

The other issues above come from the audit and have not been reproduced yet.
Each one will be reproduced, ideally as a failing test, before it is fixed.
