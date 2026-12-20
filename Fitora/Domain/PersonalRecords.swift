import Foundation

/// Personal-record and per-exercise history rules, as pure functions of the
/// workout log. They used to be private view model methods (with debug prints),
/// testable only by running a whole workout through the view model.
enum PersonalRecords {

    /// The heaviest weight logged for `exerciseName` in each workout that has it,
    /// oldest first. Workouts where it had no weight are left out.
    static func bestWeightPerWorkout(for exerciseName: String,
                                     in history: [CompletedWorkout]) -> [(date: Date, weight: Double)] {
        history.compactMap { workout -> (date: Date, weight: Double)? in
            guard let exercise = workout.exercises.first(where: { $0.name == exerciseName }) else { return nil }
            let best = heaviestWeight(in: exercise)
            return best > 0 ? (workout.date, best) : nil
        }
        .sorted { $0.date < $1.date }
    }

    /// The new PRs in a just-finished workout, compared with `history` (which
    /// must not yet contain that workout). Rules:
    /// - only completed, weight-based exercises with a weight count;
    /// - the first time an exercise is logged is not a PR (nothing to beat);
    /// - a PR must be strictly heavier than every earlier workout's best.
    static func detect(in exercises: [Exercise], comparedWith history: [CompletedWorkout]) -> [PRRecord] {
        exercises.compactMap { exercise in
            guard exercise.isCompleted, !exercise.isTimeBased else { return nil }
            let weight = heaviestWeight(in: exercise)
            guard weight > 0,
                  let previousBest = bestWeightPerWorkout(for: exercise.name, in: history).map(\.weight).max(),
                  weight > previousBest else { return nil }
            return PRRecord(exerciseName: exercise.name, weight: weight, previousBest: previousBest)
        }
    }

    static func heaviestWeight(in exercise: Exercise) -> Double {
        exercise.sets.compactMap(\.weight).max() ?? 0
    }
}
