import Foundation

/// Personal-record and per-exercise history rules, as pure functions of the
/// workout log. They used to be private view model methods (with debug prints),
/// testable only by running a whole workout through the view model.
/// One point of an exercise's progress chart: its heaviest weight in one
/// workout. It carries the IDs of the workout and the exercise entry, so an edit
/// or delete changes exactly that entry (M2: edits used to match by date).
struct ExerciseHistoryPoint: Identifiable, Hashable {
    let workoutID: UUID
    let exerciseID: UUID
    let date: Date
    let weight: Double

    var id: String { "\(workoutID)/\(exerciseID)" }
}

enum PersonalRecords {

    /// The heaviest weight logged for the exercise with this base name in each
    /// workout that has it, oldest first. Workouts where it had no weight are
    /// left out. Matches `baseName`, so renamed entries are included (H4).
    static func history(for baseName: String, in workouts: [CompletedWorkout]) -> [ExerciseHistoryPoint] {
        workouts.compactMap { workout -> ExerciseHistoryPoint? in
            guard let exercise = workout.exercises.first(where: { $0.baseName == baseName }) else { return nil }
            let best = heaviestWeight(in: exercise)
            guard best > 0 else { return nil }
            return ExerciseHistoryPoint(workoutID: workout.id, exerciseID: exercise.id,
                                        date: workout.date, weight: best)
        }
        .sorted { $0.date < $1.date }
    }

    /// The new PRs in a just-finished workout, compared with `history` (which
    /// must not yet contain that workout). Rules:
    /// - only completed, weight-based exercises with a weight count, and only
    ///   their working and failure sets (`heaviestWeight`);
    /// - the first time an exercise is logged is not a PR (nothing to beat);
    /// - a PR must be strictly heavier than every earlier workout's best.
    static func detect(in exercises: [Exercise], comparedWith history: [CompletedWorkout]) -> [PRRecord] {
        exercises.compactMap { exercise in
            guard exercise.isCompleted, !exercise.isTimeBased else { return nil }
            let weight = heaviestWeight(in: exercise)
            guard weight > 0,
                  let previousBest = Self.history(for: exercise.baseName, in: history).map(\.weight).max(),
                  weight > previousBest else { return nil }
            return PRRecord(exerciseName: exercise.name, weight: weight, previousBest: previousBest)
        }
    }

    /// The heaviest weight of the exercise's working and failure sets: what a
    /// chart point shows and a PR compares. Warm-up sets don't count (M5).
    ///
    /// Reps are deliberately not considered: the chart plots weight, and a PR
    /// based on an estimated 1-rep max would disagree with it. Sets have no
    /// done/not-done state of their own (the user checks off whole exercises),
    /// so "only finished sets" means only checked-off exercises, which
    /// `detect` already requires.
    static func heaviestWeight(in exercise: Exercise) -> Double {
        exercise.sets.filter { $0.type != .warmUp }.compactMap(\.weight).max() ?? 0
    }
}
