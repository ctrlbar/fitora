# ADR 0001: How Fitora stores data (Stage 2)

- **Status:** Accepted, December 2026
- **Context:** Fitora v1.2 is on the App Store, so any change to storage must
  carry real users' data across without loss.

## The problem

v1.2 kept every collection as a JSON blob in `UserDefaults`. Three things went
wrong with that design (details in [KNOWN-ISSUES.md](../KNOWN-ISSUES.md)):

- **C2:** a decode failure became an empty list, and the next save wrote the
  empty list over the real data.
- **C3:** saves ran on a concurrent background queue, so they could land out of
  order, or not at all if the app was killed.
- **No schema version.** Nothing recorded what format the data was in, so the
  app couldn't tell an old format from a corrupt one, and migrations were done
  by guessing (the sample-routine checks in H2).

And the in-progress workout existed as two live copies (C1).

## Decisions

### 1. One JSON file per collection, in Application Support, with a schema version

`FileStore` writes `routines.json`, `history.json`, `profile.json`,
`custom-exercises.json`, `active-workout.json` and `app-state.json`. Each file is
an envelope: `{"schemaVersion": 2, "data": ...}`.

- **Why files, not UserDefaults:** UserDefaults is meant for small preferences.
  It loads everything into memory at launch, and gives no control over when a
  write reaches disk. Files are what Apple recommends for app data of this kind.
- **Why a version per file:** a future model change can migrate version 2 to
  version 3 deliberately, instead of guessing from the data's shape.

### 2. Writes are synchronous and atomic

`Data.write(options: .atomic)` writes a temporary file and renames it, so a crash
mid-save leaves either the old file or the new one.

- **Why synchronous, on the main actor:** the data is tens of KB and encodes in
  well under a millisecond. Once `save` returns, the data is on disk, so a kill
  right after can't lose it.
- **Rejected for now: an `actor` that writes in the background.** It would move
  encoding off the main thread, but make every save asynchronous, which brings
  back the question of whether the last save finished before the app was
  killed (the C3 problem). It would also need a flush when the app goes to the
  background. Worth it if the history grows to megabytes; not today. The
  `FileStore` interface wouldn't need to change.

### 3. Reads never destroy data

- A file that can't be decoded is copied to `backups/` before `load` returns nil.
- A file whose `schemaVersion` is **newer** than this build understands (for
  example, after installing an older TestFlight build) is backed up, not read.
- The first backup of a file is never replaced by a later one.

### 4. A one-time import from UserDefaults

`LegacyUserDefaultsImporter` runs on the first launch of the new version:

- Each v1.2 value is decoded and saved to its file. A value that can't be
  decoded is copied byte for byte to `backups/legacy-<key>.json`.
- **The UserDefaults values are left in place.** If something goes wrong, the
  data can still be recovered. They can be removed in a later release, once the
  import is known to work in the field.
- `app-state.json` is written **last**. Its presence means the import is done;
  if the app is killed mid-import, the next launch simply runs it again.

It's tested against real data exported from a v1.2-format install
(`FitoraTests/Fixtures/v1.2-userdefaults.json`), and was checked by upgrading a
simulator that had v1.2 data in place.

### 5. The workout session is the only copy edited during a workout

During a workout, every edit to that day goes to the session (`activeDay`)
through one `editDay` helper. The routine template is replaced by the session,
with checkmarks cleared, when the workout finishes, so last session's values
still pre-fill the next one. The session also stores its routine's ID and name,
so it can be finished, even after a relaunch, if the routine is deleted or a
different routine is made active.

### 6. Switching units converts the stored numbers

Weights are stored in the unit the user has selected. Switching kg/lbs converts
every stored weight once (H3).

- **Rejected: storing everything in kg and converting for display.** It's the
  textbook design, but every weight in the app is also a text field in the
  user's unit (about a dozen places), and time-based exercises reuse the
  `weight` field for seconds. Canonical storage would need all of those changed
  at once, and a mistake in one would quietly corrupt data. Converting on switch
  is one function with tests. Revisit this if weights move to a dedicated type.

## Deliberately not done in Stage 2

- **SwiftData or Core Data.** SwiftData needs iOS 17, and the app supports
  iOS 16. The data is small and only ever loaded whole, so a database adds
  migration machinery without solving a current problem.
- **Repository protocols.** The roadmap listed four repositories. With one
  storage backend and one consumer, a protocol per collection would only add
  indirection. Tests use the real `FileStore` in a temporary folder, which also
  tests the actual file format. Protocols can be extracted in Stage 3 if the
  view-model split needs fakes.
- **Separate `LoggedSet` and history types (H4).** History still stores
  `Exercise` values and matches exercises by name. Giving exercises a stable
  reference is planned, but it changes the history format, so it should be a
  deliberate schema version 3 migration of its own. (Done in Stage 4 with
  `Exercise.baseName`, not separate types: see ADR 0003.)
- **Removing `isCompleted` from saved models.** It's meaningful in the saved
  session, so it stays. Templates are saved with it cleared. `isExpanded`, which
  was pure view state, was removed (M4).

## Consequences

- Data now lives in `Application Support/Fitora/`, and is included in device
  backups.
- Every future change to a saved model needs a schema version bump and a
  migration step, plus a fixture test like the one for v1.2.
- The view model still owns all state. Splitting it is Stage 3.
