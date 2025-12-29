import Foundation

struct ExerciseData {
    static var sampleRoutines: [Routine] {
        let warmUpNote = "Choose a light weight to warm up your muscles."
        let workingNote = "Choose a manageable weight that feels a little difficult."
        let failureNote = "Choose a weight that's heavy and push to failure while maintaining proper form."
        
        let standardSets = [
            WorkoutSet(reps: 8, weight: 0, type: .warmUp, notes: warmUpNote),
            WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
            WorkoutSet(reps: 8, weight: 0, type: .failure, notes: failureNote)
        ]
        
        // Push Day
        let pushExercises = [
            Exercise(name: "Barbell Bench Press - Medium Grip", category: "strength", target: "Chest", sets: standardSets, imagePaths: ["Barbell_Bench_Press_-_Medium_Grip/0.jpg", "Barbell_Bench_Press_-_Medium_Grip/1.jpg"]),
            Exercise(name: "Incline Dumbbell Press", category: "strength", target: "Upper Chest", sets: standardSets, imagePaths: ["Incline_Dumbbell_Press/0.jpg", "Incline_Dumbbell_Press/1.jpg"]),
            Exercise(name: "Barbell Shoulder Press", category: "strength", target: "Shoulders", sets: standardSets, imagePaths: ["Barbell_Shoulder_Press/0.jpg", "Barbell_Shoulder_Press/1.jpg"]),
            Exercise(name: "Side Lateral Raise", category: "strength", target: "Side Delts", sets: standardSets, imagePaths: ["Side_Lateral_Raise/0.jpg", "Side_Lateral_Raise/1.jpg"]),
            Exercise(name: "Triceps Pushdown - V-Bar Attachment", category: "strength", target: "Triceps", sets: standardSets, imagePaths: ["Triceps_Pushdown_-_V-Bar_Attachment/0.jpg", "Triceps_Pushdown_-_V-Bar_Attachment/1.jpg"]),
            Exercise(name: "Dips - Triceps Version", category: "strength", target: "Triceps", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .failure, notes: failureNote)
            ], imagePaths: ["Dips_-_Triceps_Version/0.jpg", "Dips_-_Triceps_Version/1.jpg"])
        ]
        
        // Pull Day
        let pullExercises = [
            Exercise(name: "Wide-Grip Lat Pulldown", category: "strength", target: "Lats", sets: standardSets, imagePaths: ["Wide-Grip_Lat_Pulldown/0.jpg", "Wide-Grip_Lat_Pulldown/1.jpg"]),
            Exercise(name: "Seated Cable Rows", category: "strength", target: "Back", sets: standardSets, imagePaths: ["Seated_Cable_Rows/0.jpg", "Seated_Cable_Rows/1.jpg"]),
            Exercise(name: "Bent Over Barbell Row", category: "strength", target: "Mid Back", sets: standardSets, imagePaths: ["Bent_Over_Barbell_Row/0.jpg", "Bent_Over_Barbell_Row/1.jpg"]),
            Exercise(name: "Dumbbell Bicep Curl", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .failure, notes: failureNote)
            ], imagePaths: ["Dumbbell_Bicep_Curl/0.jpg", "Dumbbell_Bicep_Curl/1.jpg"]),
            Exercise(name: "Alternate Hammer Curl", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .failure, notes: failureNote)
            ], imagePaths: ["Alternate_Hammer_Curl/0.jpg", "Alternate_Hammer_Curl/1.jpg"])
        ]
        
        // Legs Day
        let legsExercises = [
            Exercise(name: "Barbell Squat", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .warmUp, notes: warmUpNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .failure, notes: failureNote)
            ], imagePaths: ["Barbell_Squat/0.jpg", "Barbell_Squat/1.jpg"]),
            Exercise(name: "Romanian Deadlift", category: "strength", target: "Hamstrings", sets: standardSets, imagePaths: ["Romanian_Deadlift/0.jpg", "Romanian_Deadlift/1.jpg"]),
            Exercise(name: "Seated Leg Curl", category: "strength", target: "Hamstrings", sets: standardSets, imagePaths: ["Seated_Leg_Curl/0.jpg", "Seated_Leg_Curl/1.jpg"]),
            Exercise(name: "Leg Extensions", category: "strength", target: "Quads", sets: standardSets, imagePaths: ["Leg_Extensions/0.jpg", "Leg_Extensions/1.jpg"])
        ]
        
        // Full Body Day (Specific)
        let fullBodyExercises = [
            Exercise(name: "Barbell Squat", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 6, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Barbell_Squat/0.jpg", "Barbell_Squat/1.jpg"]),
            Exercise(name: "Romanian Deadlift", category: "strength", target: "Hamstrings", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Romanian_Deadlift/0.jpg", "Romanian_Deadlift/1.jpg"]),
            Exercise(name: "Barbell Bench Press - Medium Grip", category: "strength", target: "Chest", sets: [
                WorkoutSet(reps: 6, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Barbell_Bench_Press_-_Medium_Grip/0.jpg", "Barbell_Bench_Press_-_Medium_Grip/1.jpg"]),
            Exercise(name: "Seated Cable Rows", category: "strength", target: "Mid Back", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Seated_Cable_Rows/0.jpg", "Seated_Cable_Rows/1.jpg"]),
            Exercise(name: "Barbell Shoulder Press", category: "strength", target: "Shoulders", sets: [
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Barbell_Shoulder_Press/0.jpg", "Barbell_Shoulder_Press/1.jpg"]),
            Exercise(name: "Wide-Grip Lat Pulldown", category: "strength", target: "Lats", sets: [
                WorkoutSet(reps: 10, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Wide-Grip_Lat_Pulldown/0.jpg", "Wide-Grip_Lat_Pulldown/1.jpg"]),
            Exercise(name: "Side Lateral Raise", category: "strength", target: "Side Delts", sets: [
                WorkoutSet(reps: 15, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 15, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Side_Lateral_Raise/0.jpg", "Side_Lateral_Raise/1.jpg"]),
            Exercise(name: "Hanging Leg Raise", category: "strength", target: "Core", sets: [
                WorkoutSet(reps: 12, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: 0, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: 0, type: .working, notes: workingNote)
            ], imagePaths: ["Hanging_Leg_Raise/0.jpg", "Hanging_Leg_Raise/1.jpg"])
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
