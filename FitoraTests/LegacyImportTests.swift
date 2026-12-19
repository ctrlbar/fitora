import XCTest
@testable import Fitora

/// Tests of the one-time move from v1.2 storage (UserDefaults) to `FileStore`,
/// using real data exported from a v1.2-format install (Fixtures/).
final class LegacyImportTests: FitoraTestCase {

    /// Puts the v1.2 fixture into the legacy UserDefaults suite, byte for byte.
    @discardableResult
    private func installV12Fixture() throws -> [String: Data] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "v1.2-userdefaults", withExtension: "json"),
                                "Fixture missing from the test bundle")
        let fixture = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try XCTUnwrap(fixture["data"] as? [String: String])
        var raw: [String: Data] = [:]
        for (key, json) in strings {
            raw[key] = Data(json.utf8)
            legacyDefaults.set(raw[key], forKey: key)
        }
        for (key, value) in try XCTUnwrap(fixture["integers"] as? [String: Int]) {
            legacyDefaults.set(value, forKey: key)
        }
        return raw
    }

    func testV12DataIsImported() async throws {
        let raw = try installV12Fixture()
        let legacyHistory = try JSONDecoder().decode([CompletedWorkout].self, from: XCTUnwrap(raw["workout_history"]))
        let legacyRoutines = try JSONDecoder().decode([Routine].self, from: XCTUnwrap(raw["saved_routines"]))

        let viewModel = try await makeLoadedViewModel()

        XCTAssertEqual(viewModel.workoutHistory, legacyHistory, "History must come across unchanged")
        let customs = legacyRoutines.filter(\.isCustom)
        XCTAssertFalse(customs.isEmpty)
        XCTAssertEqual(viewModel.routines.filter(\.isCustom), customs)
        XCTAssertEqual(viewModel.userProfile.unitSystem, .metric)
        XCTAssertTrue(viewModel.userProfile.hasOnboarded)
        // Old random sample IDs are replaced by the stable bundled ones (H2).
        XCTAssertEqual(viewModel.routines.filter { !$0.isCustom }.map(\.id),
                       ExerciseData.sampleRoutines.map(\.id))
        XCTAssertEqual(store.backupFileNames(), [])
    }

    func testImportedDataIsInTheStoreAndSurvivesRelaunch() async throws {
        try installV12Fixture()
        let first = try await makeLoadedViewModel()

        // Even with the legacy data gone, the next launch reads the store.
        legacyDefaults.removePersistentDomain(forName: suiteName)
        let relaunched = try await relaunch()

        XCTAssertEqual(relaunched.workoutHistory, first.workoutHistory)
        XCTAssertEqual(relaunched.routines, first.routines)
    }

    func testLegacyDataIsLeftInPlace() async throws {
        let raw = try installV12Fixture()
        _ = try await makeLoadedViewModel()
        XCTAssertEqual(legacyDefaults.data(forKey: "workout_history"), raw["workout_history"])
    }

    func testImportRunsOnlyOnce() async throws {
        try installV12Fixture()
        let first = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: first, weight: 100)
        performWorkout(in: first, routine: routine, day: day, exercise: squat, weight: 100)

        // The legacy history is still in UserDefaults; it must not be re-imported over the new workout.
        let relaunched = try await relaunch()

        XCTAssertEqual(relaunched.workoutHistory.count, first.workoutHistory.count)
        XCTAssertEqual(relaunched.workoutHistory.last?.routineName, "Test Routine")
    }

    func testUnreadableLegacyValueIsBackedUpAndTheRestImported() async throws {
        try installV12Fixture()
        let garbage = Data("{ not history".utf8)
        legacyDefaults.set(garbage, forKey: "workout_history")

        let viewModel = try await makeLoadedViewModel()

        XCTAssertEqual(store.backupData(named: "legacy-workout_history.json"), garbage)
        XCTAssertTrue(viewModel.workoutHistory.isEmpty)
        XCTAssertFalse(viewModel.routines.filter(\.isCustom).isEmpty, "Other data still imports")
    }

    func testActiveRoutineAndActiveWorkoutAreImported() async throws {
        var custom = Routine(name: "Mine", days: [WorkoutDay(name: "A", exercises: [])], isCustom: true)
        custom.days[0].exercises = [Exercise(name: "Squat", category: "strength",
                                             sets: [WorkoutSet(reps: 5, weight: 80, type: .working)])]
        legacyDefaults.set(try JSONEncoder().encode([custom]), forKey: "saved_routines")
        legacyDefaults.set(custom.id.uuidString, forKey: "active_routine_id")
        let session = ActiveWorkoutSession(routineId: custom.id, dayId: custom.days[0].id,
                                           startTime: Date().addingTimeInterval(-120), activeDay: custom.days[0])
        legacyDefaults.set(try JSONEncoder().encode(session), forKey: "active_workout_session")

        let viewModel = try await makeLoadedViewModel()

        XCTAssertEqual(viewModel.activeRoutine?.id, custom.id)
        XCTAssertTrue(viewModel.isWorkoutInProgress, "An in-progress workout must survive the upgrade")
        XCTAssertEqual(viewModel.activeDay?.exercises.first?.sets.first?.weight, 80)
    }

    func testFreshInstallStartsWithSamplesOnly() async throws {
        let viewModel = try await makeLoadedViewModel()
        XCTAssertEqual(viewModel.routines.map(\.id), ExerciseData.sampleRoutines.map(\.id))
        XCTAssertTrue(viewModel.workoutHistory.isEmpty)
    }
}
