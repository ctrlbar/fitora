# ADR 0002: How far to split the view model (Stage 3)

Status: accepted, 2026-12-19

## Context

At the baseline, one `FitoraViewModel` (1,036 lines) owned everything: data
loading and saving, routines, history, profile, the workout session, the rest
timer, the workout clock, the tutorial, formatting, and lifecycle hooks. Two
problems came from that, beyond size:

- **Redraws.** The clock and the rest timer were `@Published` values updated
  every second. Every view observing the view model (all four tabs) was asked
  to re-evaluate once or twice a second for the whole workout.
- **Testability.** Rules such as PR detection were private methods that could
  only be tested by running a whole workout through the view model.

Separately, each exercise screen made its own `ExerciseViewModel`, so the
exercise library was downloaded twice per launch with no cache (H7).

## Decisions

1. **The rest timer is its own object (`RestTimer`), passed through the
   environment.** It has its own state, its own once-a-second updates and no
   connection to workout data. Only the toolbar label and the popup observe it.
   It stores the end date instead of a countdown, which fixes H6. Notifications
   go through a one-method protocol so tests can use a fake: it's the only
   way to check scheduling without the system notification center.

2. **The workout clock is not state.** `elapsedTime` is computed from the start
   date. The text that shows it uses `TimelineView`, which redraws only itself.

3. **The exercise library is one shared object (`ExerciseCatalog`), created in
   `FitoraApp`.** It caches to disk, refreshes weekly, and shares concurrent
   downloads. Fetching goes through a protocol so tests can count downloads.

4. **Pure rules move to plain functions; their state does not move.**
   `PersonalRecords` (PR detection, best weight per workout) and `TutorialFlow`
   (step navigation, as methods on `TutorialProgress`) have no state of their
   own and are tested directly. Tutorial progress stays in the profile, where
   it's saved; a separate tutorial object would have needed a second copy kept
   in sync with it.

5. **The rest stays in `FitoraViewModel`.** What remains (711 lines) is the
   app's data (routines, history, profile, custom exercises) plus the workout
   session. They are coupled by design: finishing a workout writes the session
   to history *and* back into the routine, and `editDay` sends each edit to
   either the session or the routine. Splitting them into separate objects
   would need them to reference each other, which adds structure without
   removing any coupling. It is tested through `FitoraTestCase`, with a real
   store in a temporary folder.

6. **Dependencies are created once in `FitoraApp`.** It owns the view model, the
   rest timer and the catalog, and hands them down (`ContentView(viewModel:)`,
   `.environmentObject`). Tests create their own. No container or service
   locator: three objects don't need one.

## Not done, on purpose

- No protocols for the view model or the store: each has one implementation,
  and tests use the real ones against temporary folders.
- No coordinator or router layer: navigation is simple SwiftUI navigation.
- No move to `@Observable` (iOS 17): the app supports iOS 16.
- The 24 `.tutorialBeacon(...)` call sites still repeat the same three
  arguments. A shorter helper would be a cosmetic change across many views.

## Consequences

- During a workout, only the clock text and the rest-timer label redraw each
  second.
- The exercise library downloads once, then loads from the cache in about no
  time on later launches. The first download took about 20 s in the
  simulator: the second source needs one request per exercise, now capped at
  8 at a time.
- 74 tests: 22 added in this stage (rest timer, catalog, PR rules,
  tutorial flow, time formatting).
- Sheets get the environment objects from their presenting view. Checked on
  iOS 27; not checked on an iOS 16 device.
