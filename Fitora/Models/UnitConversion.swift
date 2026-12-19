import Foundation

/// Converts stored weights when the user switches between kg and lbs (issue H3).
///
/// Weights are stored in the unit the user had selected when they entered them.
/// Before this, switching units only changed the label, so 225 lbs became
/// "225 kg". Now every stored weight is converted at the moment of the switch.
///
/// Why not store everything in kg and convert for display? Every weight field in
/// the app is also an input field in the user's unit, and time-based exercises
/// reuse the `weight` field to hold seconds. Converting on switch fixes the bug
/// with one change in one place. See docs/adr/0001-persistence.md.
enum UnitConversion {

    static let kilogramsPerPound = 0.45359237

    /// The factor to multiply a weight by to go from one unit system to the other.
    static func weightFactor(from old: UnitSystem, to new: UnitSystem) -> Double {
        switch (old, new) {
        case (.imperial, .metric): return kilogramsPerPound
        case (.metric, .imperial): return 1 / kilogramsPerPound
        default: return 1
        }
    }

    /// Rounds to 0.01 so repeated switching doesn't build up long decimals.
    static func convert(_ weight: Double, by factor: Double) -> Double {
        (weight * factor * 100).rounded() / 100
    }

    /// Converts set weights. Time-based exercises store seconds there; they are left alone.
    static func converting(_ exercise: Exercise, by factor: Double) -> Exercise {
        guard !exercise.isTimeBased else { return exercise }
        var exercise = exercise
        for i in exercise.sets.indices {
            exercise.sets[i].weight = exercise.sets[i].weight.map { convert($0, by: factor) }
        }
        return exercise
    }

    static func converting(_ day: WorkoutDay, by factor: Double) -> WorkoutDay {
        var day = day
        day.exercises = day.exercises.map { converting($0, by: factor) }
        return day
    }

    static func converting(_ routine: Routine, by factor: Double) -> Routine {
        var routine = routine
        routine.days = routine.days.map { converting($0, by: factor) }
        return routine
    }

    static func converting(_ workout: CompletedWorkout, by factor: Double) -> CompletedWorkout {
        var workout = workout
        workout.exercises = workout.exercises.map { converting($0, by: factor) }
        return workout
    }

    /// Converts body weight, goal weight and the weight log. Height is already
    /// stored in cm and body fat is a percentage, so neither changes.
    static func converting(_ profile: UserProfile, by factor: Double) -> UserProfile {
        var profile = profile
        profile.currentWeight = convert(profile.currentWeight, by: factor)
        profile.goalWeight = profile.goalWeight.map { convert($0, by: factor) }
        for i in profile.weightHistory.indices {
            profile.weightHistory[i].value = convert(profile.weightHistory[i].value, by: factor)
        }
        return profile
    }
}
