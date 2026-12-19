import Combine
import XCTest
@testable import Fitora

/// Regression tests for issue C1 (docs/KNOWN-ISSUES.md): a finished workout must
/// record what the user entered during that workout.
///
/// These tests describe behavior ("history matches what was entered"), not how
/// `FitoraViewModel` stores the in-progress workout, so they should keep passing
/// when the session model is redesigned in Stage 2.
@MainActor
final class WorkoutLoggingTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        // A fresh, randomly named store per test: no shared state between tests,
        // and the app's real data is never touched.
        suiteName = "FitoraTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    // MARK: - Tests

    func testFinishedWorkoutRecordsWeightEnteredDuringWorkout() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        viewModel.startWorkout(routine: routine, day: day)

        // Do what the workout screen does when the user types a new weight
        // and ticks the exercise off.
        var edited = squat
        edited.sets[0].weight = 110
        edited.isCompleted = true
        viewModel.updateExercise(edited, in: day, of: routine)
        viewModel.toggleExerciseCompletion(exerciseId: squat.id)

        viewModel.finishWorkout()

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

    // MARK: - Helpers

    /// Creates a view model on the test's private store and waits for its
    /// asynchronous initial load, so the load can't overwrite test setup later.
    private func makeLoadedViewModel() async throws -> FitoraViewModel {
        let viewModel = FitoraViewModel(defaults: defaults)
        let loaded = expectation(description: "initial data load finished")
        let cancellable = viewModel.$isDataLoaded
            .filter { $0 }
            .first()
            .sink { _ in loaded.fulfill() }
        await fulfillment(of: [loaded], timeout: 5)
        cancellable.cancel()
        return viewModel
    }

    /// Adds a custom routine with one day containing "Squat" (one set) and
    /// returns the stored values.
    private func makeRoutineWithSquat(in viewModel: FitoraViewModel,
                                      weight: Double) -> (Routine, WorkoutDay, Exercise) {
        viewModel.addRoutine(name: "Test Routine")
        let routine = viewModel.routines.last!
        viewModel.addDay(to: routine, name: "Day A")
        let day = viewModel.routines.last!.days[0]
        let squat = Exercise(name: "Squat", category: "Strength",
                             sets: [WorkoutSet(reps: 5, weight: weight, type: .working)])
        viewModel.addExercise(to: day, in: routine, exercise: squat)
        return (viewModel.routines.last!, viewModel.routines.last!.days[0], squat)
    }
}
