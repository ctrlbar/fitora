import Combine
import XCTest
@testable import Fitora

/// Base class for tests that need a `FitoraViewModel`.
///
/// Each test gets its own store in a temporary folder and its own empty
/// UserDefaults suite (where v1.2 kept its data), so tests never share state
/// with each other or with the app's real data.
@MainActor
class FitoraTestCase: XCTestCase {

    private(set) var storeDirectory: URL!
    private(set) var store: FileStore!
    private(set) var suiteName: String!
    /// The legacy (v1.2) storage. Tests put old-format data here to test the import.
    private(set) var legacyDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        storeDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("FitoraTests-\(UUID().uuidString)", isDirectory: true)
        store = FileStore(directory: storeDirectory)
        suiteName = "FitoraTests.\(UUID().uuidString)"
        legacyDefaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: storeDirectory)
        legacyDefaults.removePersistentDomain(forName: suiteName)
        store = nil
        storeDirectory = nil
        legacyDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    /// Creates a view model on the test's private store and waits for its
    /// asynchronous initial load, so the load can't overwrite test setup later.
    func makeLoadedViewModel() async throws -> FitoraViewModel {
        let viewModel = FitoraViewModel(store: store, legacyDefaults: legacyDefaults)
        try await waitUntilLoaded(viewModel)
        return viewModel
    }

    /// A second view model on the same store and legacy defaults: the next app launch.
    func relaunch() async throws -> FitoraViewModel {
        try await makeLoadedViewModel()
    }

    func waitUntilLoaded(_ viewModel: FitoraViewModel) async throws {
        let loaded = expectation(description: "initial data load finished")
        let cancellable = viewModel.$isDataLoaded
            .filter { $0 }
            .first()
            .sink { _ in loaded.fulfill() }
        // Loading normally takes milliseconds, but it is queued on the main thread,
        // which a busy CI runner can stall for several seconds (a 5 s limit failed
        // once on CI). A generous limit only costs time when the test fails anyway.
        await fulfillment(of: [loaded], timeout: 30)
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
    /// check the exercise off, finish.
    func performWorkout(in viewModel: FitoraViewModel, routine: Routine, day: WorkoutDay,
                        exercise: Exercise, weight: Double) {
        viewModel.startWorkout(routine: routine, day: day)
        setWeight(weight, of: exercise, in: viewModel, day: day, routine: routine)
        viewModel.setExerciseCompleted(exerciseId: exercise.id, true)
        viewModel.finishWorkout()
    }

    /// Edits the first set's weight the way the workout screen does: it reads the
    /// exercise from the day it shows (the session during a workout) and writes it back.
    func setWeight(_ weight: Double, of exercise: Exercise, in viewModel: FitoraViewModel,
                   day: WorkoutDay, routine: Routine) {
        let shownDay = viewModel.isWorkoutDay(day.id) ? viewModel.activeDay! : viewModel.routines
            .first { $0.id == routine.id }!.days.first { $0.id == day.id }!
        var edited = shownDay.exercises.first { $0.id == exercise.id }!
        edited.sets[0].weight = weight
        viewModel.updateExercise(edited, in: day, of: routine)
    }
}
