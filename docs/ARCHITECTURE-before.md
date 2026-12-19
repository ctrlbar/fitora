# Fitora architecture: before the refactor

This document records how Fitora v1.2 is built **as shipped**, at git tag
`v1.2-baseline` (commit `d73af07`). It is
the "before" half of a before/after story. The issues it leads to are
tracked in [KNOWN-ISSUES.md](KNOWN-ISSUES.md).

## Summary

- **Pattern:** MVVM with a single `ObservableObject`, `FitoraViewModel`
  (1,036 lines), shared by every screen.
- **Persistence:** each collection (routines, history, profile, custom
  exercises, active session) is JSON-encoded and stored as one blob in
  `UserDefaults`.
- **Networking:** `ExerciseService` downloads the exercise catalog from two
  GitHub-hosted datasets every time it is needed. Nothing is cached on disk.
- **Concurrency:** the project sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`,
  so every type is main-actor isolated by default. Saves are sent to
  `DispatchQueue.global(qos: .background)`.
- **Tests:** none at the baseline. Stage 0 added a test target and CI.

## Component diagram

```mermaid
graph TD
    App[FitoraApp] --> CV[ContentView<br/>@StateObject FitoraViewModel]
    CV --> Home[HomeView]
    CV --> RL[RoutineListView]
    CV --> RD[RoutineDetailView<br/>also the active-workout screen]
    CV --> Log[LogView]
    CV --> Set[SettingsView]
    CV --> EL[ExerciseListView<br/>@StateObject ExerciseViewModel #1]
    RD --> AE[AddExerciseView<br/>@StateObject ExerciseViewModel #2]
    Home & RL & RD & Log & Set & EL & AE -->|"@ObservedObject: call methods,<br/>some mutate @Published directly"| VM[FitoraViewModel]
    VM -->|"JSON blobs via<br/>DispatchQueue.global"| UD[(UserDefaults)]
    VM --> UN[UNUserNotificationCenter]
    VM --> T[2 x Timer<br/>workout clock, rest timer]
    EL & AE --> ES[ExerciseService]
    ES -->|1 request| Y[yuhonas/free-exercise-db<br/>exercises.json]
    ES -->|"1 tree request +<br/>1 request per exercise"| W[wrkout/exercises.json]
```

## What `FitoraViewModel` is responsible for

One class holds all of these:

| Responsibility | Where (`FitoraViewModel.swift`) |
|---|---|
| Routine, day, and exercise CRUD | `:243-414` |
| Active workout session state and the workout clock | `:11-27`, `:423-569` |
| Rest timer and its notification | `:29-34`, `:78-176` |
| Personal-record detection | `:464-498`, `:594-626` |
| Workout history editing | `:571-672` |
| Profile, body stats, and units | `:46-74`, `:675-721` |
| Persistence (save and load all collections) | `:724-921` |
| Sample-program "migrations" | `:817-902` |
| Tutorial progress | `:945-1035` |

## Data model

All models live in `Models/Models.swift` as `Codable` structs.

```mermaid
classDiagram
    Routine "1" *-- "many" WorkoutDay
    WorkoutDay "1" *-- "many" Exercise
    Exercise "1" *-- "many" WorkoutSet
    CompletedWorkout "1" *-- "many" Exercise
    class Routine { id, name, isCustom, category? }
    class WorkoutDay { id, name }
    class Exercise { id, name, category, isExpanded, isCompleted, isTimeBased }
    class WorkoutSet { id, reps, weight?, type, isCompleted, notes }
    class CompletedWorkout { id, date, routineName, dayName?, duration? }
```

The same `Exercise` type plays three roles:

1. **Template**: what you plan to do, stored inside a `Routine`.
2. **Log**: what you did, stored inside a `CompletedWorkout`.
3. **UI state**: `isExpanded` and `isCompleted` are saved with the data.

History refers to routines, days, and exercises **by name**, not by ID.
Weights are stored as typed, with no unit attached.

## Workout lifecycle as implemented

```mermaid
sequenceDiagram
    actor U as User
    participant RD as RoutineDetailView
    participant VM as FitoraViewModel
    participant UD as UserDefaults

    U->>RD: Start Routine
    RD->>VM: startWorkout(routine, day)
    VM->>VM: activeDay = copy of day (snapshot)
    U->>RD: types a weight
    RD->>VM: updateExercise(...)
    VM->>VM: writes into routines[...] (the template)
    VM-->>UD: saveRoutines() on a background queue
    U->>RD: checks exercise off
    RD->>VM: toggleExerciseCompletion (activeDay and template)
    U->>RD: Finish Routine
    RD->>VM: finishWorkout()
    VM->>VM: log activeDay.exercises (the snapshot)
    VM->>VM: detect PRs, set lastPRRecords
    VM->>VM: resetWorkoutState() clears lastPRRecords
    VM-->>UD: saveHistory() on a background queue
    VM-->>RD: show summary (lastPRRecords is already empty)
```

The two crossed paths in this diagram, editing the template but saving
the snapshot, and setting the PRs then clearing them, are issues
[C1](KNOWN-ISSUES.md#c1-logged-workout-does-not-match-what-the-user-entered)
and [H1](KNOWN-ISSUES.md#h1-detected-prs-are-never-shown).

## App launch and persistence

1. `ContentView` creates `FitoraViewModel`. Its `init` calls `loadData()`.
2. `loadData()` reads each `UserDefaults` blob on a background queue and
   decodes it with `try?`. A failed decode becomes an empty array.
3. Back on the main queue it runs the sample-program checks, may regenerate
   the sample routines, and then restores any in-progress workout.
4. The splash screen waits for `isDataLoaded` and at least 2 seconds.
5. The active session is saved when the app resigns active, enters the
   background, or terminates, and on start and checkbox changes.

## What is reasonable as-is

Not everything here needs changing:

- Models are value types, which are easy to copy and reason about.
- The workout clock is computed from the start time, so it cannot drift.
- Timer and Combine closures capture `[weak self]`. No retain cycles were found.
- Catalog decoding runs off the main thread, and images use an `NSCache`.
