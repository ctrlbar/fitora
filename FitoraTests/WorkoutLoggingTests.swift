import XCTest
@testable import Fitora

/// Regression tests for issue C1 (docs/KNOWN-ISSUES.md): a finished workout must
/// record what the user entered during that workout.
///
/// These tests describe behavior ("history matches what was entered"), not how
/// `FitoraViewModel` stores the in-progress workout, so they should keep passing
/// when the session model is redesigned in Stage 2.
final class WorkoutLoggingTests: FitoraTestCase {

    func testFinishedWorkoutRecordsWeightEnteredDuringWorkout() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 110)

        let logged = try XCTUnwrap(viewModel.workoutHistory.last?.exercises.first)
        XCTAssertEqual(logged.name, "Squat")
        XCTAssertEqual(logged.sets.first?.weight, 110, "History must record the weight entered during the workout")
    }

    func testExerciseAddedDuringWorkoutIsRecorded() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        viewModel.startWorkout(routine: routine, day: day)

        // Complete the planned exercise.
        var completedSquat = squat
        completedSquat.isCompleted = true
        viewModel.updateExercise(completedSquat, in: day, of: routine)
        viewModel.toggleExerciseCompletion(exerciseId: squat.id)

        // Add a new exercise mid-workout (what AddExerciseView does), then complete it.
        var lunge = Exercise(name: "Lunge", category: "Strength",
                             sets: [WorkoutSet(reps: 10, weight: 20, type: .working)])
        viewModel.addExercise(to: day, in: routine, exercise: lunge)
        lunge.isCompleted = true
        viewModel.updateExercise(lunge, in: day, of: routine)
        viewModel.toggleExerciseCompletion(exerciseId: lunge.id)

        viewModel.finishWorkout()

        let loggedNames = viewModel.workoutHistory.last?.exercises.map(\.name) ?? []
        XCTAssertEqual(loggedNames, ["Squat", "Lunge"])
    }
}
