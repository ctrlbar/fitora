import XCTest
@testable import Fitora

/// L3: a workout can be discarded. Before, the only way out was Finish, which
/// logged it.
final class CancelWorkoutTests: FitoraTestCase {

    func testDiscardingLogsNothingAndKeepsTheRoutinesPlan() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.startWorkout(routine: routine, day: day)
        setWeight(140, of: squat, in: viewModel, day: day, routine: routine)
        viewModel.setExerciseCompleted(exerciseId: squat.id, true)

        viewModel.cancelWorkout()

        XCTAssertFalse(viewModel.isWorkoutInProgress)
        XCTAssertNil(viewModel.activeDay)
        XCTAssertTrue(viewModel.workoutHistory.isEmpty, "A discarded workout is not logged")
        XCTAssertFalse(viewModel.showWorkoutSummary)
        let template = try XCTUnwrap(viewModel.routines.last?.days.first?.exercises.first)
        XCTAssertEqual(template.sets.first?.weight, 100, "Values from the discarded workout don't carry over")
        XCTAssertFalse(template.isCompleted)
    }

    func testDiscardedWorkoutDoesNotComeBackAfterRelaunch() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, _) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.startWorkout(routine: routine, day: day)

        viewModel.cancelWorkout()
        let reloaded = try await relaunch()

        XCTAssertFalse(reloaded.isWorkoutInProgress)
        XCTAssertFalse(store.exists(StoreFile.activeWorkout))
    }
}
