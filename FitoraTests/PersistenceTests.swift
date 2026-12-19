import XCTest
@testable import Fitora

/// Regression tests for issues C3 (saves could land out of order or late) and
/// C2 (data that failed to decode was silently replaced and overwritten).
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
        let stored = try storedRoutines()
        let storedSquat = stored.first { $0.id == routine.id }?.days.first?.exercises.first
        XCTAssertEqual(storedSquat?.sets.first?.weight, 50)
    }

    func testFinishedWorkoutIsInStorageAsSoonAsFinishReturns() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 105)

        let data = try XCTUnwrap(defaults.data(forKey: "workout_history"))
        let history = try JSONDecoder().decode([CompletedWorkout].self, from: data)
        XCTAssertEqual(history.last?.exercises.first?.sets.first?.weight, 105)
    }

    func testDataSurvivesRelaunch() async throws {
        let first = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: first, weight: 100)
        performWorkout(in: first, routine: routine, day: day, exercise: squat, weight: 120)

        // A second view model on the same store plays the role of the next app launch.
        let relaunched = try await makeLoadedViewModel()

        XCTAssertTrue(relaunched.routines.contains { $0.id == routine.id })
        XCTAssertEqual(relaunched.workoutHistory.last?.exercises.first?.sets.first?.weight, 120)
    }

    // MARK: - C2: unreadable data is preserved, never silently overwritten

    func testUnreadableHistoryIsBackedUpBeforeAnythingIsSaved() async throws {
        let unreadable = Data("not valid workout JSON".utf8)
        defaults.set(unreadable, forKey: "workout_history")

        let viewModel = try await makeLoadedViewModel()
        // Trigger a history save, which used to overwrite the original bytes.
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)

        XCTAssertEqual(defaults.data(forKey: "workout_history.unreadable-backup"), unreadable,
                       "The original bytes must be kept so the data can be recovered")
    }

    func testUnreadableRoutinesAreBackedUp() async throws {
        let unreadable = Data("{ broken".utf8)
        defaults.set(unreadable, forKey: "saved_routines")

        _ = try await makeLoadedViewModel()

        XCTAssertEqual(defaults.data(forKey: "saved_routines.unreadable-backup"), unreadable)
    }

    func testReadableDataCreatesNoBackup() async throws {
        let first = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: first, weight: 100)
        performWorkout(in: first, routine: routine, day: day, exercise: squat, weight: 100)

        _ = try await makeLoadedViewModel()

        XCTAssertNil(defaults.data(forKey: "workout_history.unreadable-backup"))
        XCTAssertNil(defaults.data(forKey: "saved_routines.unreadable-backup"))
    }

    // MARK: - Helpers

    private func storedRoutines() throws -> [Routine] {
        let data = try XCTUnwrap(defaults.data(forKey: "saved_routines"))
        return try JSONDecoder().decode([Routine].self, from: data)
    }
}
