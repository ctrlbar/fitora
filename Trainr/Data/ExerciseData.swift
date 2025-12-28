import Foundation

struct ExerciseData {
    static let allExercises = [
        // Chest
        "Bench Press", "Incline Bench Press", "Dumbbell Bench Press", "Incline Dumbbell Press",
        "Chest Fly (Machine or DB)", "Push-Up", "Weighted Push-Up", "Dips", "Weighted Dips",
        
        // Back
        "Pull-Up", "Weighted Pull-Up", "Chin-Up", "Weighted Chin-Up", "Lat Pulldown",
        "Barbell Row", "Dumbbell Row", "Chest-Supported Row", "Seated Cable Row",
        "T-Bar Row", "Inverted Row",
        
        // Shoulders
        "Overhead Press", "Dumbbell Shoulder Press", "Handstand Push-Up", "Lateral Raise",
        "Front Raise", "Rear Delt Fly", "Face Pull",
        
        // Quads
        "Squat", "Front Squat", "Hack Squat", "Leg Press", "Goblet Squat",
        "Bulgarian Split Squat", "Lunges", "Step-Ups", "Leg Extension",
        
        // Hamstrings & Glutes
        "Deadlift", "Romanian Deadlift", "Dumbbell Romanian Deadlift", "Hip Thrust",
        "Lying Leg Curl", "Seated Leg Curl",
        
        // Biceps
        "Barbell Curl", "Dumbbell Curl", "Hammer Curl", "Preacher Curl", "Chin-Up (Underhand)",
        
        // Triceps
        "Close-Grip Bench Press", "Skull Crushers", "Cable Pushdown", "Overhead Tricep Extension",
        "Dips (Upright)", "Tricep Extension", "Tricep Dips",
        
        // Core
        "Plank", "Hanging Leg Raise", "Weighted Hanging Leg Raise", "Cable Crunch", "Ab Wheel Rollout", "Hanging Leg Raises",
        
        // Calves
        "Standing Calf Raise", "Seated Calf Raise",
        
        // Carries & Conditioning
        "Farmer Carry", "Weighted Carry", "Sled Push"
    ].sorted()
    
    static let targets: [String: String] = [
        // Chest
        "Bench Press": "Chest", "Incline Bench Press": "Upper Chest", "Dumbbell Bench Press": "Chest",
        "Incline Dumbbell Press": "Upper Chest", "Chest Fly (Machine or DB)": "Chest",
        "Push-Up": "Chest", "Weighted Push-Up": "Chest", "Dips": "Chest", "Weighted Dips": "Chest",
        
        // Back
        "Pull-Up": "Lats", "Weighted Pull-Up": "Lats", "Chin-Up": "Lats", "Weighted Chin-Up": "Lats",
        "Lat Pulldown": "Lats", "Barbell Row": "Mid Back", "Dumbbell Row": "Back",
        "Chest-Supported Row": "Mid Back", "Seated Cable Row": "Back", "T-Bar Row": "Mid Back",
        "Inverted Row": "Back",
        
        // Shoulders
        "Overhead Press": "Shoulders", "Dumbbell Shoulder Press": "Shoulders",
        "Handstand Push-Up": "Shoulders", "Lateral Raise": "Side Delts", "Front Raise": "Front Delts",
        "Rear Delt Fly": "Rear Delts", "Face Pull": "Rear Delts",
        
        // Quads
        "Squat": "Quads", "Front Squat": "Quads", "Hack Squat": "Quads", "Leg Press": "Quads",
        "Goblet Squat": "Quads", "Bulgarian Split Squat": "Quads", "Lunges": "Quads",
        "Step-Ups": "Quads", "Leg Extension": "Quads",
        
        // Hamstrings & Glutes
        "Deadlift": "Posterior Chain", "Romanian Deadlift": "Hamstrings",
        "Dumbbell Romanian Deadlift": "Hamstrings", "Hip Thrust": "Glutes",
        "Lying Leg Curl": "Hamstrings", "Seated Leg Curl": "Hamstrings",
        
        // Biceps
        "Barbell Curl": "Biceps", "Dumbbell Curl": "Biceps", "Hammer Curl": "Biceps",
        "Preacher Curl": "Biceps", "Chin-Up (Underhand)": "Biceps",
        
        // Triceps
        "Close-Grip Bench Press": "Triceps", "Skull Crushers": "Triceps", "Cable Pushdown": "Triceps",
        "Overhead Tricep Extension": "Triceps", "Dips (Upright)": "Triceps", "Tricep Extension": "Triceps", "Tricep Dips": "Triceps",
        
        // Core
        "Plank": "Core", "Hanging Leg Raise": "Core", "Weighted Hanging Leg Raise": "Core",
        "Cable Crunch": "Core", "Ab Wheel Rollout": "Core", "Hanging Leg Raises": "Core",
        
        // Calves
        "Standing Calf Raise": "Calves", "Seated Calf Raise": "Calves",
        
        // Carries & Conditioning
        "Farmer Carry": "Grip / Core", "Weighted Carry": "Grip / Core", "Sled Push": "Conditioning"
    ]
    
    static func targetFor(_ exercise: String) -> String {
        return targets[exercise] ?? "General"
    }
    
    static var sampleRoutines: [Routine] {
        // Removed notes as requested
        let standardSets = [
            WorkoutSet(reps: 8, weight: 0, type: .warmUp),
            WorkoutSet(reps: 8, weight: 0, type: .working),
            WorkoutSet(reps: 8, weight: 0, type: .failure)
        ]
        
        // Push Day
        let pushExercises = [
            Exercise(name: "Bench Press", category: "Chest", target: "Chest", sets: standardSets),
            Exercise(name: "Incline Dumbbell Press", category: "Chest", target: "Upper Chest", sets: standardSets),
            Exercise(name: "Overhead Press", category: "Shoulders", target: "Shoulders", sets: standardSets),
            Exercise(name: "Lateral Raise", category: "Shoulders", target: "Side Delts", sets: standardSets),
            Exercise(name: "Tricep Extension", category: "Triceps", target: "Triceps", sets: standardSets),
            Exercise(name: "Tricep Dips", category: "Triceps", target: "Triceps", sets: [WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .failure)])
        ]
        
        // Pull Day
        let pullExercises = [
            Exercise(name: "Lat Pulldown", category: "Back", target: "Lats", sets: standardSets),
            Exercise(name: "Seated Cable Row", category: "Back", target: "Back", sets: standardSets),
            Exercise(name: "T-Bar Row", category: "Back", target: "Mid Back", sets: standardSets),
            Exercise(name: "Dumbbell Curl", category: "Biceps", target: "Biceps", sets: [WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .failure)]),
            Exercise(name: "Hammer Curl", category: "Biceps", target: "Biceps", sets: [WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .failure)])
        ]
        
        // Legs Day
        let legsExercises = [
            Exercise(name: "Hack Squat", category: "Legs", target: "Quads", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .warmUp),
                WorkoutSet(reps: 8, weight: 0, type: .working),
                WorkoutSet(reps: 8, weight: 0, type: .working),
                WorkoutSet(reps: 8, weight: 0, type: .failure)
            ]),
            Exercise(name: "Romanian Deadlift", category: "Legs", target: "Hamstrings", sets: standardSets),
            Exercise(name: "Seated Leg Curl", category: "Legs", target: "Hamstrings", sets: standardSets),
            Exercise(name: "Leg Extension", category: "Legs", target: "Quads", sets: standardSets)
        ]
        
        // Full Body Day (Specific)
        let fullBodyExercises = [
            Exercise(name: "Hack Squat", category: "Legs", target: "Quads", sets: [
                WorkoutSet(reps: 6, weight: 0, type: .working), WorkoutSet(reps: 6, weight: 0, type: .working), WorkoutSet(reps: 6, weight: 0, type: .working)
            ]),
            Exercise(name: "Romanian Deadlift", category: "Legs", target: "Hamstrings", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .working)
            ]),
            Exercise(name: "Barbell Bench Press", category: "Chest", target: "Chest", sets: [
                WorkoutSet(reps: 6, weight: 0, type: .working), WorkoutSet(reps: 6, weight: 0, type: .working), WorkoutSet(reps: 6, weight: 0, type: .working)
            ]),
            Exercise(name: "Chest-Supported Row", category: "Back", target: "Mid Back", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .working)
            ]),
            Exercise(name: "Overhead Dumbbell Press", category: "Shoulders", target: "Shoulders", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working), WorkoutSet(reps: 8, weight: 0, type: .working)
            ]),
            Exercise(name: "Lat Pulldown", category: "Back", target: "Lats", sets: [
                WorkoutSet(reps: 10, weight: 0, type: .working), WorkoutSet(reps: 10, weight: 0, type: .working)
            ]),
            Exercise(name: "Dumbbell Lateral Raises", category: "Shoulders", target: "Side Delts", sets: [
                WorkoutSet(reps: 15, weight: 0, type: .working), WorkoutSet(reps: 15, weight: 0, type: .working)
            ]),
            Exercise(name: "Hanging Leg Raises", category: "Core", target: "Core", sets: [
                WorkoutSet(reps: 12, weight: 0, type: .working), WorkoutSet(reps: 12, weight: 0, type: .working), WorkoutSet(reps: 12, weight: 0, type: .working)
            ])
        ]
        
        return [
            Routine(
                name: "Full Body",
                description: "A classic full body workout hitting all major muscle groups.",
                days: [
                    WorkoutDay(name: "Full Body", exercises: fullBodyExercises)
                ],
                isCustom: false
            ),
            Routine(
                name: "Push Pull Legs",
                description: "A 3-day split separating pushing, pulling, and leg movements.",
                days: [
                    WorkoutDay(name: "Push Day", exercises: pushExercises),
                    WorkoutDay(name: "Pull Day", exercises: pullExercises),
                    WorkoutDay(name: "Legs Day", exercises: legsExercises)
                ],
                isCustom: false
            )
        ]
    }
}
