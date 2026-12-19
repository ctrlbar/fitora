import XCTest
@testable import Fitora

/// Regression tests for issue H1 (docs/KNOWN-ISSUES.md): PRs detected when a
/// workout finishes must still be available when the summary is shown.
final class PersonalRecordTests: FitoraTestCase {

    func testHeavierWeightIsReportedAsPRAfterFinishing() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 110)

        // The summary sheet reads lastPRRecords after finishWorkout() returns.
        XCTAssertTrue(viewModel.showWorkoutSummary)
        let pr = try XCTUnwrap(viewModel.lastPRRecords.first, "A 110 kg squat after 100 kg is a PR")
        XCTAssertEqual(viewModel.lastPRRecords.count, 1)
        XCTAssertEqual(pr.exerciseName, "Squat")
        XCTAssertEqual(pr.weight, 110)
        XCTAssertEqual(pr.previousBest, 100)
    }

    func testFirstTimeExerciseIsNotAPR() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)

        XCTAssertTrue(viewModel.lastPRRecords.isEmpty)
    }

    func testPRsFromPreviousWorkoutAreClearedWhenNextWorkoutStarts() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 110)

        viewModel.startWorkout(routine: routine, day: day)

        XCTAssertTrue(viewModel.lastPRRecords.isEmpty)
    }
}
