import XCTest
@testable import Fitora

/// Tests of what the app saves, through the view model: issue C3 (saves must be
/// ordered and immediate) and issue C2 (unreadable data must never be lost).
final class PersistenceTests: FitoraTestCase {

    // MARK: - C3: saves are ordered and immediate

    func testRapidEditsPersistTheLatestValue() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 0)

        // Simulate typing quickly: every keystroke triggers a save.
        var edited = squat
        for weight in 1...50 {
            edited.sets[0].weight = Double(weight)
            viewModel.updateExercise(edited, in: day, of: routine)
        }

        // Read straight from storage, with no waiting: the last edit must be there.
        let stored = try XCTUnwrap(store.load([Routine].self, from: StoreFile.routines))
        let storedSquat = stored.first { $0.id == routine.id }?.days.first?.exercises.first
        XCTAssertEqual(storedSquat?.sets.first?.weight, 50)
    }

    func testFinishedWorkoutIsInStorageAsSoonAsFinishReturns() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 105)

        let history = try XCTUnwrap(store.load([CompletedWorkout].self, from: StoreFile.history))
        XCTAssertEqual(history.last?.exercises.first?.sets.first?.weight, 105)
    }

    func testDataSurvivesRelaunch() async throws {
        let first = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: first, weight: 100)
        performWorkout(in: first, routine: routine, day: day, exercise: squat, weight: 120)
        first.setActiveRoutine(first.routines.first { $0.id == routine.id })

        let relaunched = try await relaunch()

        XCTAssertTrue(relaunched.routines.contains { $0.id == routine.id })
        XCTAssertEqual(relaunched.workoutHistory.last?.exercises.first?.sets.first?.weight, 120)
        XCTAssertEqual(relaunched.activeRoutine?.id, routine.id)
    }

    // MARK: - C2: unreadable data is preserved, never silently overwritten

    func testUnreadableHistoryFileIsBackedUpBeforeAnythingIsSaved() async throws {
        _ = try await makeLoadedViewModel() // set up the store
        let unreadable = Data("not valid workout JSON".utf8)
        try unreadable.write(to: storeDirectory.appendingPathComponent("history.json"))

        let viewModel = try await relaunch()
        // Trigger a history save, which replaces the unreadable file.
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)

        XCTAssertEqual(store.backupData(named: "history.unreadable.json"), unreadable,
                       "The original bytes must be kept so the data can be recovered")
    }

    func testReadableDataCreatesNoBackup() async throws {
        let first = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: first, weight: 100)
        performWorkout(in: first, routine: routine, day: day, exercise: squat, weight: 100)

        _ = try await relaunch()

        XCTAssertEqual(store.backupFileNames(), [])
    }
}
