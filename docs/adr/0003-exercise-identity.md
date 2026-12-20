# ADR 0003: What identifies an exercise in history (schema v3)

Status: accepted, 2026-12-20

## Context

History, the exercise page's progress chart and PR detection all grouped
workouts by the exercise's current `name`. Renaming an exercise in a routine
(for example "Barbell Squat" to "High Bar Squat") cut every later workout off
from the earlier ones: the chart on the catalog's Barbell Squat page stopped
at the rename, and PRs compared against nothing (H4).

Chart edits had the same root problem from the other side. A chart point was
just a date and a weight, so editing one found workouts by date, and changed
every set of every workout that day with that exercise (M2).

`Exercise.id` can't be the identity: each routine gets its own copy of an
exercise with its own ID, and the catalog page has no ID to look up by, only
the catalog's exercise.

## Decisions

1. **Add `baseName` to `Exercise`: the name it was added under.** It's set when
   the exercise is created (from the catalog, a custom exercise or a built-in)
   and a rename never changes it. History, charts and PRs group by it. The
   catalog page looks it up by its own name, which is the name exercises from
   it are added under. The log still shows `name`, what the exercise was
   called in that workout.

2. **Chart points carry IDs.** `ExerciseHistoryPoint` has the workout's ID and
   the exercise entry's ID; edits and deletes go through those. Editing a
   point changes that workout's date and its heaviest set, the set the point
   shows. Other sets and other workouts stay as they were.

3. **Schema version 3, with defaults instead of a migration step.** Schema 2
   files are read as they are: a missing `baseName` defaults to `name`, which
   is right, because before v3 nothing tracked renames. The next save writes
   version 3. There's no separate migration code to keep. A Stage 2/3 build
   that finds a version 3 file backs it up instead of overwriting it
   (ADR 0001, decision 3).

## Not done, on purpose

- **No catalog IDs as the identity.** The catalog's IDs come from two sources
  that use different schemes, sample routines are defined by name, and the
  catalog is downloaded and may be missing offline. The name an exercise was
  added under is always there.
- **No routine IDs in history.** `routineName` in a workout is only shown,
  never matched on, so a renamed routine's old workouts keep the name they had.
  That's the correct record of what happened.

## Consequences

- Renaming keeps history and PRs together. Checked in the simulator on data
  upgraded from schema 2: a workout logged after renaming Barbell Squat shows
  on the catalog's Barbell Squat chart.
- Two different exercises added under the same name share history, as they
  did before. That's how the catalog page has always worked.
- Tested with real schema-2 files saved by the app (`Fixtures/v2-*.json`).
