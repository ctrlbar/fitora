import XCTest
@testable import Fitora

/// Regression tests for issue H3: switching units must convert stored weights,
/// not just relabel them.
final class UnitConversionTests: FitoraTestCase {

    func testPoundsToKilograms() {
        let factor = UnitConversion.weightFactor(from: .imperial, to: .metric)
        XCTAssertEqual(UnitConversion.convert(225, by: factor), 102.06)
    }

    func testSwitchingBackAndForthReturnsTheSameValue() {
        var weight = 100.0
        for _ in 0..<10 {
            weight = UnitConversion.convert(weight, by: UnitConversion.weightFactor(from: .metric, to: .imperial))
            weight = UnitConversion.convert(weight, by: UnitConversion.weightFactor(from: .imperial, to: .metric))
        }
        XCTAssertEqual(weight, 100)
    }

    func testTimeBasedExercisesKeepTheirSeconds() {
        let plank = Exercise(name: "Plank", category: "core",
                             sets: [WorkoutSet(reps: 1, weight: 60, type: .working)], isTimeBased: true)
        XCTAssertEqual(UnitConversion.converting(plank, by: 0.5).sets.first?.weight, 60)
    }

    func testSwitchingUnitsConvertsAllStoredWeights() async throws {
        let viewModel = try await makeLoadedViewModel()
        viewModel.setUnitSystem(.imperial)
        viewModel.updateUserStats(height: 180, age: 30, weight: 200, bodyFat: 15)
        viewModel.updateGoalWeight(180)
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 225)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 225)
        viewModel.startWorkout(routine: routine, day: day) // a workout in progress too

        viewModel.setUnitSystem(.metric)

        XCTAssertEqual(viewModel.userProfile.unitSystem, .metric)
        XCTAssertEqual(viewModel.userProfile.currentWeight, 90.72)
        XCTAssertEqual(viewModel.userProfile.goalWeight, 81.65)
        XCTAssertEqual(viewModel.userProfile.weightHistory.last?.value, 90.72)
        XCTAssertEqual(viewModel.userProfile.height, 180, "Height is stored in cm already")
        XCTAssertEqual(viewModel.userProfile.currentBodyFat, 15)
        XCTAssertEqual(viewModel.workoutHistory.last?.exercises.first?.sets.first?.weight, 102.06)
        XCTAssertEqual(viewModel.routines.first { $0.id == routine.id }?.days.first?.exercises.first?.sets.first?.weight, 102.06)
        XCTAssertEqual(viewModel.activeDay?.exercises.first?.sets.first?.weight, 102.06)

        // ...and it is saved: PRs and charts compare like with like after a relaunch.
        let relaunched = try await relaunch()
        XCTAssertEqual(relaunched.workoutHistory.last?.exercises.first?.sets.first?.weight, 102.06)
        XCTAssertEqual(relaunched.activeDay?.exercises.first?.sets.first?.weight, 102.06)
    }

    func testSelectingTheCurrentUnitChangesNothing() async throws {
        let viewModel = try await makeLoadedViewModel()
        viewModel.setUnitSystem(.metric)
        viewModel.updateUserStats(height: 180, age: 30, weight: 80, bodyFat: 15)

        viewModel.setUnitSystem(.metric)

        XCTAssertEqual(viewModel.userProfile.currentWeight, 80)
    }

    func testEmptySetWeightsStayEmpty() {
        let exercise = Exercise(name: "Squat", category: "strength", sets: [WorkoutSet(reps: 5, weight: nil, type: .working)])
        XCTAssertNil(UnitConversion.converting(exercise, by: 2).sets.first?.weight)
    }
}
