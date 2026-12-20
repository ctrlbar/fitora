import XCTest
@testable import Fitora

/// Pure rules moved out of the view model: personal records and tutorial flow.
final class PersonalRecordRulesTests: XCTestCase {

    private func exercise(_ name: String, _ weights: [Double?], completed: Bool = true) -> Exercise {
        var e = Exercise(name: name, category: "Legs", sets: weights.map { WorkoutSet(reps: 5, weight: $0, type: .working) })
        e.isCompleted = completed
        return e
    }

    private func workout(_ day: Int, _ exercises: [Exercise]) -> CompletedWorkout {
        CompletedWorkout(date: Date(timeIntervalSinceReferenceDate: Double(day) * 86_400),
                         routineName: "R", dayName: "D", exercises: exercises)
    }

    func testBestWeightPerWorkoutIsSortedAndSkipsWorkoutsWithoutWeight() {
        let history = [
            workout(3, [exercise("Squat", [100, 110])]),
            workout(1, [exercise("Squat", [90])]),
            workout(2, [exercise("Squat", [nil])]),
            workout(4, [exercise("Bench", [60])]),
        ]
        let best = PersonalRecords.history(for: "Squat", in: history)
        XCTAssertEqual(best.map(\.weight), [90, 110])
    }

    func testPRMustBeatEveryEarlierBest() {
        let history = [workout(1, [exercise("Squat", [120])]), workout(2, [exercise("Squat", [100])])]
        XCTAssertTrue(PersonalRecords.detect(in: [exercise("Squat", [110])], comparedWith: history).isEmpty)
        XCTAssertTrue(PersonalRecords.detect(in: [exercise("Squat", [120])], comparedWith: history).isEmpty,
                      "Equal to the best is not a PR")

        let prs = PersonalRecords.detect(in: [exercise("Squat", [100, 125])], comparedWith: history)
        XCTAssertEqual(prs.map(\.weight), [125])
        XCTAssertEqual(prs.first?.previousBest, 120)
    }

    func testWarmUpSetsCountForNeitherPRsNorTheChart() {
        func squat(warmUp: Double, working: Double?) -> Exercise {
            var e = Exercise(name: "Squat", category: "Legs", sets: [
                WorkoutSet(reps: 8, weight: warmUp, type: .warmUp),
                WorkoutSet(reps: 5, weight: working, type: .working),
            ])
            e.isCompleted = true
            return e
        }
        let history = [workout(1, [squat(warmUp: 60, working: 100)])]

        // A warm-up entered heavier than the working set is not a PR.
        XCTAssertTrue(PersonalRecords.detect(in: [squat(warmUp: 120, working: 100)], comparedWith: history).isEmpty)
        // A workout with only a warm-up weight has no chart point.
        let onlyWarmUp = workout(2, [squat(warmUp: 60, working: nil)])
        XCTAssertEqual(PersonalRecords.history(for: "Squat", in: history + [onlyWarmUp]).map(\.weight), [100])
    }

    func testFirstTimeUnfinishedAndTimedExercisesAreNeverPRs() {
        let history = [workout(1, [exercise("Squat", [100])])]
        var plank = exercise("Plank", [50])
        plank.isTimeBased = true
        let candidates = [
            exercise("Deadlift", [200]),              // never logged before
            exercise("Squat", [150], completed: false), // not finished
            plank,
        ]
        XCTAssertTrue(PersonalRecords.detect(in: candidates, comparedWith: history).isEmpty)
    }
}

final class TutorialFlowTests: XCTestCase {

    func testWalksEverySectionThenCompletes() {
        var progress = TutorialProgress()
        progress.start()
        XCTAssertTrue(progress.isActive)
        XCTAssertEqual(progress.currentSection, .introduction)

        let totalSteps = TutorialSection.allCases.map { TutorialData.steps(for: $0).count }.reduce(0, +)
        var seen: [String] = []
        while let step = progress.currentStep {
            seen.append(step.id)
            progress.advance()
            XCTAssertLessThanOrEqual(seen.count, totalSteps, "Must not loop")
        }

        XCTAssertEqual(seen.count, totalSteps)
        XCTAssertTrue(progress.hasCompletedTutorial)
        XCTAssertFalse(progress.isActive)
        XCTAssertEqual(progress.completedSections.count, TutorialSection.allCases.count)
    }

    func testBackFromASectionsFirstStepGoesToThePreviousSectionsLastStep() {
        var progress = TutorialProgress()
        progress.start()
        let introCount = TutorialData.steps(for: .introduction).count
        for _ in 0..<introCount { progress.advance() }
        XCTAssertEqual(progress.currentSection, TutorialSection.allCases[1])

        progress.goBack()

        XCTAssertEqual(progress.currentSection, .introduction)
        XCTAssertEqual(progress.currentStepIndex, introCount - 1)
    }

    func testBackAtTheVeryFirstStepStaysPut() {
        var progress = TutorialProgress()
        progress.start()
        progress.goBack()
        XCTAssertEqual(progress.currentSection, .introduction)
        XCTAssertEqual(progress.currentStepIndex, 0)
    }

    func testSkipEndsTheTutorial() {
        var progress = TutorialProgress()
        progress.start()
        progress.skip()
        XCTAssertNil(progress.currentStep)
        XCTAssertFalse(progress.isActive)
        XCTAssertTrue(progress.hasSeenTutorialPrompt)
    }
}

final class SetCountTests: XCTestCase {
    private func exercise(_ weights: [Double?]) -> Exercise {
        Exercise(name: "X", category: "", sets: weights.map { WorkoutSet(reps: 8, weight: $0, type: .working) })
    }

    func testWeightedExerciseCountsOnlySetsWithAWeight() {
        XCTAssertEqual(exercise([100, nil, nil]).performedSetsLabel, "1 set")
        XCTAssertEqual(exercise([100, 0, 105]).performedSetsLabel, "2 sets")
    }

    func testBodyweightExerciseCountsEverySet() {
        XCTAssertEqual(exercise([nil, nil, nil]).performedSetsLabel, "3 sets")
    }
}
