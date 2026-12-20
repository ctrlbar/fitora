import XCTest
@testable import Fitora

/// Schema v3: history is grouped by an exercise's `baseName` (the name it was
/// added under), not its current name (H4), and history entries are edited by
/// ID, not by date (M2).
final class StableHistoryTests: FitoraTestCase {

    // MARK: - H4: renaming keeps history

    func testRenamingAnExerciseKeepsItsHistoryTogether() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)

        viewModel.renameExercise(squat, in: day, of: routine, to: "Back Squat (high bar)")
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 110)

        let points = viewModel.exerciseHistory(for: "Squat")
        XCTAssertEqual(points.map(\.weight), [100, 110],
                       "The exercise page looks history up by the name it was added under")
        XCTAssertEqual(viewModel.workoutHistory.last?.exercises.first?.name, "Back Squat (high bar)",
                       "The log still shows the name used in that workout")
    }

    func testPRsCompareAcrossARename() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)
        viewModel.renameExercise(squat, in: day, of: routine, to: "Back Squat")

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 105)

        XCTAssertEqual(viewModel.lastPRRecords.map(\.weight), [105])
        XCTAssertEqual(viewModel.lastPRRecords.first?.previousBest, 100)
    }

    // MARK: - M2: edits change one entry

    /// Two workouts on the same day, both with Squat.
    private func twoSquatWorkoutsSameDay(_ viewModel: FitoraViewModel) {
        let day = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func squat(_ weights: [Double]) -> Exercise {
            Exercise(name: "Squat", category: "Strength",
                     sets: weights.map { WorkoutSet(reps: 5, weight: $0, type: .working) })
        }
        viewModel.workoutHistory = [
            CompletedWorkout(date: day, routineName: "Morning", dayName: "A", exercises: [squat([60, 100])]),
            CompletedWorkout(date: day.addingTimeInterval(3_600), routineName: "Evening", dayName: "B",
                             exercises: [squat([80, 120])]),
        ]
    }

    func testEditingAPointChangesOnlyThatWorkoutsHeaviestSet() async throws {
        let viewModel = try await makeLoadedViewModel()
        twoSquatWorkoutsSameDay(viewModel)
        let morning = try XCTUnwrap(viewModel.exerciseHistory(for: "Squat").first)
        XCTAssertEqual(morning.weight, 100)

        viewModel.updateHistoryPoint(morning, date: morning.date, weight: 105)

        XCTAssertEqual(viewModel.workoutHistory[0].exercises[0].sets.map(\.weight), [60, 105],
                       "Only the set the point stands for changes; the warm-up keeps its weight")
        XCTAssertEqual(viewModel.workoutHistory[1].exercises[0].sets.map(\.weight), [80, 120],
                       "The other workout that day is untouched")
    }

    func testChangingAPointsDateMovesOnlyThatWorkout() async throws {
        let viewModel = try await makeLoadedViewModel()
        twoSquatWorkoutsSameDay(viewModel)
        let evening = try XCTUnwrap(viewModel.exerciseHistory(for: "Squat").last)
        let newDate = evening.date.addingTimeInterval(-86_400 * 3)

        viewModel.updateHistoryPoint(evening, date: newDate, weight: evening.weight)

        XCTAssertEqual(viewModel.workoutHistory.first { $0.routineName == "Evening" }?.date, newDate)
        XCTAssertNotEqual(viewModel.workoutHistory.first { $0.routineName == "Morning" }?.date, newDate)
    }

    func testDeletingAPointRemovesOnlyThatWorkoutsExercise() async throws {
        let viewModel = try await makeLoadedViewModel()
        twoSquatWorkoutsSameDay(viewModel)
        let morning = try XCTUnwrap(viewModel.exerciseHistory(for: "Squat").first)

        viewModel.deleteHistoryPoint(morning)

        XCTAssertEqual(viewModel.workoutHistory.map(\.routineName), ["Evening"],
                       "The morning workout had only Squat, so it goes; the evening one stays")
    }

    func testHistoryEditsAreSaved() async throws {
        let viewModel = try await makeLoadedViewModel()
        twoSquatWorkoutsSameDay(viewModel)
        let morning = try XCTUnwrap(viewModel.exerciseHistory(for: "Squat").first)
        viewModel.updateHistoryPoint(morning, date: morning.date, weight: 105)

        let reloaded = try await relaunch()

        XCTAssertEqual(reloaded.exerciseHistory(for: "Squat").map(\.weight), [105, 120])
    }

    // MARK: - Migration from schema 2

    /// Installs real schema-2 files saved by the Stage 2/3 app on a simulator.
    private func installV2Store() throws {
        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        for name in ["history", "routines", "active-workout", "app-state", "profile"] {
            let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "v2-\(name)", withExtension: "json"),
                                    "Fixture v2-\(name).json missing from the test bundle")
            try FileManager.default.copyItem(at: url, to: storeDirectory.appendingPathComponent("\(name).json"))
        }
    }

    func testSchema2DataLoadsWithBaseNamesFromCurrentNames() async throws {
        try installV2Store()

        let viewModel = try await makeLoadedViewModel()

        XCTAssertEqual(viewModel.workoutHistory.count, 7)
        let allExercises = viewModel.workoutHistory.flatMap(\.exercises)
            + viewModel.routines.flatMap { $0.days.flatMap(\.exercises) }
            + (viewModel.activeDay?.exercises ?? [])
        XCTAssertFalse(allExercises.isEmpty)
        XCTAssertTrue(allExercises.allSatisfy { $0.baseName == $0.name },
                      "Before v3 there was no rename tracking, so each exercise's base name is its name")
        XCTAssertTrue(viewModel.isWorkoutInProgress, "The saved workout in progress is restored")
        XCTAssertEqual(viewModel.exerciseHistory(for: "Barbell Squat").map(\.weight),
                       [100, 110, 120, 125, 130, 135])
        XCTAssertEqual(store.backupFileNames(), [], "Older-schema files are read, not backed up")
    }

    func testSavingAfterTheUpgradeWritesSchema3WithBaseNames() async throws {
        try installV2Store()
        let viewModel = try await makeLoadedViewModel()

        viewModel.addHistoryItem(date: Date(), exerciseName: "Barbell Squat", weight: 140)

        let saved = try JSONSerialization.jsonObject(
            with: Data(contentsOf: storeDirectory.appendingPathComponent("history.json"))) as? [String: Any]
        XCTAssertEqual(saved?["schemaVersion"] as? Int, 3)
        let workouts = try XCTUnwrap(saved?["data"] as? [[String: Any]])
        let firstExercise = try XCTUnwrap((workouts.first?["exercises"] as? [[String: Any]])?.first)
        XCTAssertEqual(firstExercise["baseName"] as? String, "Barbell Squat")
    }
}
