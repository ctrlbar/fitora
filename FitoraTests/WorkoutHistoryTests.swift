import XCTest
@testable import Fitora

/// Regression tests for issues M1 (deleting a routine mid-workout discarded the
/// workout) and M3 (finishing could replace a manual history entry).
final class WorkoutHistoryTests: FitoraTestCase {

    func testDeletingRoutineMidWorkoutStillLogsTheWorkout() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        viewModel.startWorkout(routine: routine, day: day)
        setWeight(115, of: squat, in: viewModel, day: day, routine: routine)
        viewModel.toggleExerciseCompletion(exerciseId: squat.id)

        viewModel.deleteRoutine(routine)
        viewModel.finishWorkout()

        let logged = try XCTUnwrap(viewModel.workoutHistory.last, "The workout must not be discarded")
        XCTAssertEqual(logged.routineName, "Test Routine")
        XCTAssertEqual(logged.exercises.map(\.name), ["Squat"])
        XCTAssertEqual(logged.exercises.first?.sets.first?.weight, 115)
        XCTAssertTrue(viewModel.showWorkoutSummary)
    }

    func testDeletingRoutineByOffsetMidWorkoutStillLogsTheWorkout() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.startWorkout(routine: routine, day: day)
        viewModel.setExerciseCompleted(exerciseId: squat.id, true)

        let index = try XCTUnwrap(viewModel.routines.firstIndex { $0.id == routine.id })
        viewModel.deleteRoutine(at: IndexSet(integer: index))
        viewModel.finishWorkout()

        XCTAssertEqual(viewModel.workoutHistory.last?.exercises.map(\.name), ["Squat"])
    }

    /// The gap left open in Stage 1: delete the routine, then the app is killed
    /// before Finish. The saved session is self-contained now, so it survives.
    func testWorkoutOfDeletedRoutineSurvivesRelaunch() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.startWorkout(routine: routine, day: day)
        setWeight(117.5, of: squat, in: viewModel, day: day, routine: routine)
        viewModel.setExerciseCompleted(exerciseId: squat.id, true)
        viewModel.deleteRoutine(routine)

        let relaunched = try await relaunch()
        XCTAssertTrue(relaunched.isWorkoutInProgress)
        relaunched.finishWorkout()

        XCTAssertEqual(relaunched.workoutHistory.last?.routineName, "Test Routine")
        XCTAssertEqual(relaunched.workoutHistory.last?.exercises.first?.sets.first?.weight, 117.5)
    }

    func testFinishingDoesNotReplaceManualEntryForSameRoutineAndDay() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.addManualWorkout(date: Date(), routineName: routine.name, dayName: day.name)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)

        XCTAssertEqual(viewModel.workoutHistory.count, 2, "The manual entry must be kept")
    }

    func testTwoWorkoutsInARowAreBothLogged() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 105)

        XCTAssertEqual(viewModel.workoutHistory.compactMap { $0.exercises.first?.sets.first?.weight },
                       [100, 105])
    }
}
