import XCTest
@testable import Fitora

/// Tests of the Stage 2 session design: during a workout, the session is the
/// only copy of the day that is edited; the routine template is updated from it
/// once, when the workout finishes.
final class WorkoutSessionTests: FitoraTestCase {

    private func templateSquat(_ viewModel: FitoraViewModel, _ routine: Routine) -> Exercise? {
        viewModel.routines.first { $0.id == routine.id }?.days.first?.exercises.first
    }

    func testTemplateIsUnchangedWhileWorkingOut() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        viewModel.startWorkout(routine: routine, day: day)
        setWeight(110, of: squat, in: viewModel, day: day, routine: routine)

        XCTAssertEqual(viewModel.activeDay?.exercises.first?.sets.first?.weight, 110)
        XCTAssertEqual(templateSquat(viewModel, routine)?.sets.first?.weight, 100)
    }

    func testFinishingWritesSessionBackAsNextPlanWithoutCheckmarks() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)

        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 110)

        let template = try XCTUnwrap(templateSquat(viewModel, routine))
        XCTAssertEqual(template.sets.first?.weight, 110, "Last session's values pre-fill the next one")
        XCTAssertFalse(template.isCompleted)
    }

    func testNextWorkoutStartsUncheckedWithLastValues() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 110)

        viewModel.startWorkout(routine: routine, day: day)

        XCTAssertEqual(viewModel.activeDay?.exercises.first?.sets.first?.weight, 110)
        XCTAssertEqual(viewModel.activeDay?.exercises.first?.isCompleted, false)
    }

    func testSessionEditsSurviveAppKill() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.startWorkout(routine: routine, day: day)
        setWeight(112.5, of: squat, in: viewModel, day: day, routine: routine)

        let relaunched = try await relaunch()

        XCTAssertTrue(relaunched.isWorkoutInProgress)
        XCTAssertEqual(relaunched.activeDay?.exercises.first?.sets.first?.weight, 112.5)
    }

    func testReorderAndDeleteDuringWorkoutStickAfterFinish() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        let bench = Exercise(name: "Bench", category: "Strength", sets: [WorkoutSet(reps: 5, weight: 60, type: .working)])
        let row = Exercise(name: "Row", category: "Strength", sets: [WorkoutSet(reps: 5, weight: 50, type: .working)])
        viewModel.addExercise(to: day, in: routine, exercise: bench)
        viewModel.addExercise(to: day, in: routine, exercise: row)

        viewModel.startWorkout(routine: routine, day: day)
        viewModel.moveExercise(in: routine, day: day, from: 2, to: 0)   // Row, Squat, Bench
        viewModel.deleteExercise(bench, from: day, in: routine)          // Row, Squat
        XCTAssertEqual(viewModel.routines.first { $0.id == routine.id }?.days.first?.exercises.map(\.name),
                       ["Squat", "Bench", "Row"], "The template waits for Finish")
        viewModel.setExerciseCompleted(exerciseId: squat.id, true)
        viewModel.finishWorkout()

        XCTAssertEqual(viewModel.routines.first { $0.id == routine.id }?.days.first?.exercises.map(\.name),
                       ["Row", "Squat"])
    }

    func testEditingAnotherDayDuringWorkoutEditsItsTemplate() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, _) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.addDay(to: routine, name: "Day B")
        let dayB = try XCTUnwrap(viewModel.routines.first { $0.id == routine.id }?.days.last)

        viewModel.startWorkout(routine: routine, day: day)
        let curl = Exercise(name: "Curl", category: "Strength", sets: [])
        viewModel.addExercise(to: dayB, in: routine, exercise: curl)

        XCTAssertEqual(viewModel.routines.first { $0.id == routine.id }?.days.last?.exercises.map(\.name), ["Curl"])
        XCTAssertEqual(viewModel.activeDay?.exercises.map(\.name), ["Squat"])
    }

    func testChangingActiveRoutineMidWorkoutLogsTheWorkoutsRoutine() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        viewModel.startWorkout(routine: routine, day: day)
        viewModel.setExerciseCompleted(exerciseId: squat.id, true)

        viewModel.setActiveRoutine(viewModel.routines.first { !$0.isCustom })
        viewModel.finishWorkout()

        XCTAssertEqual(viewModel.workoutHistory.last?.routineName, "Test Routine")
    }

    /// L4: the routine a workout was started from stays the active routine after a relaunch.
    func testStartedRoutineIsStillActiveAfterRelaunch() async throws {
        let viewModel = try await makeLoadedViewModel()
        let (routine, day, squat) = makeRoutineWithSquat(in: viewModel, weight: 100)
        performWorkout(in: viewModel, routine: routine, day: day, exercise: squat, weight: 100)

        let relaunched = try await relaunch()

        XCTAssertEqual(relaunched.activeRoutine?.id, routine.id)
    }
}
