import Combine
import XCTest
@testable import Fitora

/// Base class for tests that need a `FitoraViewModel`.
///
/// Each test gets its own randomly named `UserDefaults` suite, so tests never
/// share state with each other or with the app's real data.
@MainActor
class FitoraTestCase: XCTestCase {

    private(set) var suiteName: String!
    private(set) var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "FitoraTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    /// Creates a view model on the test's private store and waits for its
    /// asynchronous initial load, so the load can't overwrite test setup later.
    func makeLoadedViewModel() async throws -> FitoraViewModel {
        let viewModel = FitoraViewModel(defaults: defaults)
        try await waitUntilLoaded(viewModel)
        return viewModel
    }

    func waitUntilLoaded(_ viewModel: FitoraViewModel) async throws {
        let loaded = expectation(description: "initial data load finished")
        let cancellable = viewModel.$isDataLoaded
            .filter { $0 }
            .first()
            .sink { _ in loaded.fulfill() }
        await fulfillment(of: [loaded], timeout: 5)
        cancellable.cancel()
    }

    /// Adds a custom routine with one day containing "Squat" (one set) and
    /// returns the stored values.
    func makeRoutineWithSquat(in viewModel: FitoraViewModel,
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

    /// Runs one workout the way the UI does: start, set the first set's weight,
    /// tick the exercise off, finish.
    func performWorkout(in viewModel: FitoraViewModel, routine: Routine, day: WorkoutDay,
                        exercise: Exercise, weight: Double) {
        viewModel.startWorkout(routine: routine, day: day)
        var edited = viewModel.routines.first { $0.id == routine.id }!
            .days.first { $0.id == day.id }!
            .exercises.first { $0.id == exercise.id }!
        edited.sets[0].weight = weight
        edited.isCompleted = true
        viewModel.updateExercise(edited, in: day, of: routine)
        viewModel.toggleExerciseCompletion(exerciseId: exercise.id)
        viewModel.finishWorkout()
    }
}
