import CryptoKit
import Foundation

struct ExerciseData {
    /// The bundled sample programs.
    ///
    /// Every ID is derived from the routine name and the item's position, so the
    /// samples get the same IDs on every launch and every refresh. They used to be
    /// regenerated with random IDs, which broke anything that referred to a sample,
    /// such as the saved active routine (issue H2).
    static let sampleRoutines: [Routine] = withStableIDs(makeSampleRoutines())

    private static func makeSampleRoutines() -> [Routine] {
        // v29: clear descriptive notes for sample routines
        let warmUpNote = ""
        let workingNote = ""
        let failureNote = ""
        
        let standardSets = [
            WorkoutSet(reps: 8, weight: nil, type: .warmUp, notes: warmUpNote),
            WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
            WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
        ]
        
        // Push Day
        let pushExercises = [
            Exercise(name: "Barbell Bench Press - Medium Grip", category: "strength", target: "Chest", sets: standardSets, imagePaths: ["Barbell_Bench_Press_-_Medium_Grip/0.jpg", "Barbell_Bench_Press_-_Medium_Grip/1.jpg"]),
            Exercise(name: "Incline Dumbbell Press", category: "strength", target: "Upper Chest", sets: standardSets, imagePaths: ["Incline_Dumbbell_Press/0.jpg", "Incline_Dumbbell_Press/1.jpg"]),
            Exercise(name: "Barbell Shoulder Press", category: "strength", target: "Shoulders", sets: standardSets, imagePaths: ["Barbell_Shoulder_Press/0.jpg", "Barbell_Shoulder_Press/1.jpg"]),
            Exercise(name: "Side Lateral Raise", category: "strength", target: "Side Delts", sets: standardSets, imagePaths: ["Side_Lateral_Raise/0.jpg", "Side_Lateral_Raise/1.jpg"]),
            Exercise(name: "Triceps Pushdown - V-Bar Attachment", category: "strength", target: "Triceps", sets: standardSets, imagePaths: ["Triceps_Pushdown_-_V-Bar_Attachment/0.jpg", "Triceps_Pushdown_-_V-Bar_Attachment/1.jpg"]),
            Exercise(name: "Dips - Triceps Version", category: "strength", target: "Triceps", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Dips_-_Triceps_Version/0.jpg", "Dips_-_Triceps_Version/1.jpg"])
        ]
        
        // Pull Day
        let pullExercises = [
            Exercise(name: "Wide-Grip Lat Pulldown", category: "strength", target: "Lats", sets: standardSets, imagePaths: ["Wide-Grip_Lat_Pulldown/0.jpg", "Wide-Grip_Lat_Pulldown/1.jpg"]),
            Exercise(name: "Seated Cable Rows", category: "strength", target: "Back", sets: standardSets, imagePaths: ["Seated_Cable_Rows/0.jpg", "Seated_Cable_Rows/1.jpg"]),
            Exercise(name: "Bent Over Barbell Row", category: "strength", target: "Mid Back", sets: standardSets, imagePaths: ["Bent_Over_Barbell_Row/0.jpg", "Bent_Over_Barbell_Row/1.jpg"]),
            Exercise(name: "Dumbbell Bicep Curl", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Dumbbell_Bicep_Curl/0.jpg", "Dumbbell_Bicep_Curl/1.jpg"]),
            Exercise(name: "Alternate Hammer Curl", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Alternate_Hammer_Curl/0.jpg", "Alternate_Hammer_Curl/1.jpg"])
        ]
        
        // Legs Day
        let legsExercises = [
            Exercise(name: "Barbell Squat", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .warmUp, notes: warmUpNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Barbell_Squat/0.jpg", "Barbell_Squat/1.jpg"]),
            Exercise(name: "Romanian Deadlift", category: "strength", target: "Hamstrings", sets: standardSets, imagePaths: ["Romanian_Deadlift/0.jpg", "Romanian_Deadlift/1.jpg"]),
            Exercise(name: "Seated Leg Curl", category: "strength", target: "Hamstrings", sets: standardSets, imagePaths: ["Seated_Leg_Curl/0.jpg", "Seated_Leg_Curl/1.jpg"]),
            Exercise(name: "Leg Extensions", category: "strength", target: "Quads", sets: standardSets, imagePaths: ["Leg_Extensions/0.jpg", "Leg_Extensions/1.jpg"])
        ]
        
        // Full Body Day (Specific)
        let fullBodyExercises = [
            Exercise(name: "Barbell Squat", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 6, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Barbell_Squat/0.jpg", "Barbell_Squat/1.jpg"]),
            Exercise(name: "Romanian Deadlift", category: "strength", target: "Hamstrings", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Romanian_Deadlift/0.jpg", "Romanian_Deadlift/1.jpg"]),
            Exercise(name: "Barbell Bench Press - Medium Grip", category: "strength", target: "Chest", sets: [
                WorkoutSet(reps: 6, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 6, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Barbell_Bench_Press_-_Medium_Grip/0.jpg", "Barbell_Bench_Press_-_Medium_Grip/1.jpg"]),
            Exercise(name: "Seated Cable Rows", category: "strength", target: "Mid Back", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Seated_Cable_Rows/0.jpg", "Seated_Cable_Rows/1.jpg"]),
            Exercise(name: "Barbell Shoulder Press", category: "strength", target: "Shoulders", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Barbell_Shoulder_Press/0.jpg", "Barbell_Shoulder_Press/1.jpg"]),
            Exercise(name: "Wide-Grip Lat Pulldown", category: "strength", target: "Lats", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Wide-Grip_Lat_Pulldown/0.jpg", "Wide-Grip_Lat_Pulldown/1.jpg"]),
            Exercise(name: "Side Lateral Raise", category: "strength", target: "Side Delts", sets: [
                WorkoutSet(reps: 15, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 15, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Side_Lateral_Raise/0.jpg", "Side_Lateral_Raise/1.jpg"]),
            Exercise(name: "Hanging Leg Raise", category: "strength", target: "Core", sets: [
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote)
            ], imagePaths: ["Hanging_Leg_Raise/0.jpg", "Hanging_Leg_Raise/1.jpg"])
        ]
        
        // Dumbbell Upper Push Day
        let dumbbellPushExercises = [
            Exercise(name: "Dumbbell Bench Press", category: "strength", target: "Chest", sets: standardSets, imagePaths: ["Dumbbell_Bench_Press/0.jpg", "Dumbbell_Bench_Press/1.jpg"]),
            Exercise(name: "Incline Dumbbell Press", category: "strength", target: "Upper Chest", sets: standardSets, imagePaths: ["Incline_Dumbbell_Press/0.jpg", "Incline_Dumbbell_Press/1.jpg"]),
            Exercise(name: "Side Lateral Raise", category: "strength", target: "Side Delts", sets: standardSets, imagePaths: ["Side_Lateral_Raise/0.jpg", "Side_Lateral_Raise/1.jpg"]),
            Exercise(name: "Dumbbell Tricep Extension - Pronated Grip", category: "strength", target: "Triceps", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Dumbbell_Tricep_Extension_-Pronated_Grip/0.jpg", "Dumbbell_Tricep_Extension_-Pronated_Grip/1.jpg"])
        ]

        // Dumbbell Upper Pull Day
        let dumbbellPullExercises = [
            Exercise(name: "Bent Over Two-Dumbbell Row", category: "strength", target: "Mid Back", sets: standardSets, imagePaths: ["Bent_Over_Two-Dumbbell_Row/0.jpg", "Bent_Over_Two-Dumbbell_Row/1.jpg"]),
            Exercise(name: "One-Arm Dumbbell Row", category: "strength", target: "Lats", sets: standardSets, imagePaths: ["One-Arm_Dumbbell_Row/0.jpg", "One-Arm_Dumbbell_Row/1.jpg"]),
            Exercise(name: "Bent-Arm Dumbbell Pullover", category: "strength", target: "Lats", sets: standardSets, imagePaths: ["Bent-Arm_Dumbbell_Pullover/0.jpg", "Bent-Arm_Dumbbell_Pullover/1.jpg"]),
            Exercise(name: "Dumbbell Bicep Curl", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Dumbbell_Bicep_Curl/0.jpg", "Dumbbell_Bicep_Curl/1.jpg"]),
            Exercise(name: "Alternate Hammer Curl", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Alternate_Hammer_Curl/0.jpg", "Alternate_Hammer_Curl/1.jpg"])
        ]

        // Dumbbell Legs & Core Day
        let dumbbellLegsExercises = [
            Exercise(name: "Dumbbell Squat", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .warmUp, notes: warmUpNote),
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Dumbbell_Squat/0.jpg", "Dumbbell_Squat/1.jpg"]),
            Exercise(name: "Dumbbell Lunge", category: "strength", target: "Quads", sets: standardSets, imagePaths: ["Dumbbell_Lunges/0.jpg", "Dumbbell_Lunges/1.jpg"]),
            Exercise(name: "Stiff-Legged Dumbbell Deadlift", category: "strength", target: "Hamstrings", sets: standardSets, imagePaths: ["Stiff-Legged_Dumbbell_Deadlift/0.jpg", "Stiff-Legged_Dumbbell_Deadlift/1.jpg"]),
            Exercise(name: "Dumbbell Calf Raise", category: "strength", target: "Calves", sets: [
                WorkoutSet(reps: 15, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 15, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 15, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Calf_Raise_On_A_Dumbbell/0.jpg", "Calf_Raise_On_A_Dumbbell/1.jpg"])
        ]

        // Bodyweight Push Day (Chest, Shoulders, Triceps)
        let bodyweightPushExercises = [
            Exercise(name: "Pushups", category: "strength", target: "Chest", sets: [
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Pushups/0.jpg", "Pushups/1.jpg"]),
            Exercise(name: "Decline Push-Up", category: "strength", target: "Upper Chest", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Decline_Push-Up/0.jpg", "Decline_Push-Up/1.jpg"]),
            Exercise(name: "Push-Ups - Close Triceps Position", category: "strength", target: "Triceps", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Push-Ups_-_Close_Triceps_Position/0.jpg", "Push-Ups_-_Close_Triceps_Position/1.jpg"]),
            Exercise(name: "Dips - Chest Version", category: "strength", target: "Chest", sets: [
                WorkoutSet(reps: 10, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 10, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Dips_-_Chest_Version/0.jpg", "Dips_-_Chest_Version/1.jpg"])
        ]

        // Bodyweight Pull Day (Back, Biceps)
        let bodyweightPullExercises = [
            Exercise(name: "Pullups", category: "strength", target: "Lats", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Pullups/0.jpg", "Pullups/1.jpg"]),
            Exercise(name: "Chin-Up", category: "strength", target: "Biceps", sets: [
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 8, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Chin-Up/0.jpg", "Chin-Up/1.jpg"])
        ]

        // Bodyweight Legs Day (Quads, Glutes, Hamstrings)
        let bodyweightLegsExercises = [
            Exercise(name: "Bodyweight Squat", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 18, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 18, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 18, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Bodyweight_Squat/0.jpg", "Bodyweight_Squat/1.jpg"]),
            Exercise(name: "Bodyweight Walking Lunge", category: "strength", target: "Quads", sets: [
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Bodyweight_Walking_Lunge/0.jpg", "Bodyweight_Walking_Lunge/1.jpg"]),
            Exercise(name: "Single Leg Glute Bridge", category: "strength", target: "Glutes", sets: [
                WorkoutSet(reps: 14, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 14, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 14, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Single_Leg_Glute_Bridge/0.jpg", "Single_Leg_Glute_Bridge/1.jpg"])
        ]

        // Bodyweight Core Day
        let bodyweightCoreExercises = [
            Exercise(name: "Hanging Leg Raise", category: "strength", target: "Core", sets: [
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 12, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Hanging_Leg_Raise/0.jpg", "Hanging_Leg_Raise/1.jpg"]),
            Exercise(name: "Mountain Climbers", category: "strength", target: "Core", sets: [
                WorkoutSet(reps: 20, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 20, weight: nil, type: .working, notes: workingNote),
                WorkoutSet(reps: 20, weight: nil, type: .failure, notes: failureNote)
            ], imagePaths: ["Mountain_Climbers/0.jpg", "Mountain_Climbers/1.jpg"])
        ]

        return [
            Routine(
                name: "Full Body",
                description: "A classic full body routine hitting all major muscle groups.",
                days: [
                    WorkoutDay(name: "Full Body", exercises: fullBodyExercises)
                ],
                isCustom: false,
                category: .fullGym
            ),
            Routine(
                name: "Push Pull Legs",
                description: "A 3-day split separating pushing, pulling, and leg movements.",
                days: [
                    WorkoutDay(name: "Push Day", exercises: pushExercises),
                    WorkoutDay(name: "Pull Day", exercises: pullExercises),
                    WorkoutDay(name: "Legs Day", exercises: legsExercises)
                ],
                isCustom: false,
                category: .fullGym
            ),
            Routine(
                name: "Dumbbell Push Pull Legs",
                description: "A 3-day dumbbell-only split for home or minimal gym setups.",
                days: [
                    WorkoutDay(name: "Upper Push", exercises: dumbbellPushExercises),
                    WorkoutDay(name: "Upper Pull", exercises: dumbbellPullExercises),
                    WorkoutDay(name: "Legs & Core", exercises: dumbbellLegsExercises)
                ],
                isCustom: false,
                category: .dumbbellsOnly
            ),
            Routine(
                name: "Bodyweight Push Pull Legs",
                description: "A 4-day bodyweight routine targeting all major muscle groups with no equipment needed.",
                days: [
                    WorkoutDay(name: "Push (Chest, Shoulders, Triceps)", exercises: bodyweightPushExercises),
                    WorkoutDay(name: "Pull (Back, Biceps)", exercises: bodyweightPullExercises),
                    WorkoutDay(name: "Legs (Quads, Glutes, Hamstrings)", exercises: bodyweightLegsExercises),
                    WorkoutDay(name: "Core", exercises: bodyweightCoreExercises)
                ],
                isCustom: false,
                category: .bodyweight
            )
        ]
    }

    /// Replaces every ID in `routines` with one derived from the routine name and
    /// position. This also gives each set its own ID: sets copied from a shared
    /// array, like `standardSets`, used to share theirs.
    private static func withStableIDs(_ routines: [Routine]) -> [Routine] {
        var routines = routines
        for r in routines.indices {
            let routinePath = "fitora.sample/" + routines[r].name
            routines[r].id = stableUUID(routinePath)
            for d in routines[r].days.indices {
                let dayPath = "\(routinePath)/day\(d)"
                routines[r].days[d].id = stableUUID(dayPath)
                for e in routines[r].days[d].exercises.indices {
                    let exercisePath = "\(dayPath)/exercise\(e)"
                    routines[r].days[d].exercises[e].id = stableUUID(exercisePath)
                    for s in routines[r].days[d].exercises[e].sets.indices {
                        routines[r].days[d].exercises[e].sets[s].id = stableUUID("\(exercisePath)/set\(s)")
                    }
                }
            }
        }
        return routines
    }

    /// A UUID that is always the same for the same `key`: the first 16 bytes of
    /// its SHA-256 hash, with the RFC 9562 version-8 and variant bits set.
    private static func stableUUID(_ key: String) -> UUID {
        var bytes = Array(SHA256.hash(data: Data(key.utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x80 // version 8 (custom)
        bytes[8] = (bytes[8] & 0x3F) | 0x80 // RFC variant
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
