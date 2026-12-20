import Foundation

enum SetType: String, CaseIterable, Codable, Identifiable {
    case warmUp = "Warm Up"
    case working = "Working Set"
    case failure = "Failure Set"

    var id: String { self.rawValue }
}

enum ProgramCategory: String, CaseIterable, Codable, Identifiable {
    case fullGym = "Full Gym"
    case dumbbellsOnly = "Dumbbells Only"
    case bodyweight = "Bodyweight"
    case atHomeBodyweight = "At Home - Bodyweight Only"
    case atHomePullUpBar = "At Home - Pull Up Bar + Bodyweight"

    var id: String { self.rawValue }

    var displayName: String {
        return self.rawValue
    }

    var icon: String {
        switch self {
        case .fullGym:
            return "figure.strengthtraining.traditional"
        case .dumbbellsOnly:
            return "dumbbell.fill"
        case .bodyweight:
            return "figure.walk"
        case .atHomeBodyweight:
            return "figure.walk"
        case .atHomePullUpBar:
            return "figure.climbing"
        }
    }
}

struct WorkoutSet: Identifiable, Codable, Hashable {
    var id = UUID()
    var reps: Int
    var weight: Double?
    var type: SetType
    var isCompleted: Bool = false
    var notes: String = ""
}

struct Exercise: Identifiable, Codable, Hashable {
    var id = UUID()
    /// The name shown, which the user can change.
    var name: String
    /// The name the exercise was added under (from the catalog, a custom
    /// exercise or a built-in). Never changed by a rename. History, charts and
    /// PRs group by it, so renaming an exercise in a routine keeps its history
    /// together, and the catalog's exercise page finds it (H4).
    var baseName: String
    var category: String
    var target: String?
    var notes: String = ""
    var sets: [WorkoutSet] = []
    var imagePaths: [String] = [] // New field for ExerciseDB integration
    var isCompleted: Bool = false
    var isTimeBased: Bool = false
    
    enum CodingKeys: String, CodingKey {
        // `isExpanded` was saved by v1.2; it is now view state and ignored when decoding.
        case id, name, baseName, category, target, notes, sets, imagePaths, isCompleted, isTimeBased
    }
    
    init(id: UUID = UUID(), name: String, baseName: String? = nil, category: String, target: String? = nil, notes: String = "", sets: [WorkoutSet] = [], imagePaths: [String] = [], isTimeBased: Bool = false) {
        self.id = id
        self.name = name
        self.baseName = baseName ?? name
        self.category = category
        self.target = target
        self.notes = notes
        self.sets = sets
        self.imagePaths = imagePaths
        self.isTimeBased = isTimeBased
    }

    /// Reads every saved format. Data from before schema 3 has no `baseName`;
    /// nothing tracked renames then, so the current name is the best base name.
    /// Fields added after v1.2 default the same way.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        baseName = try c.decodeIfPresent(String.self, forKey: .baseName) ?? name
        category = try c.decode(String.self, forKey: .category)
        target = try c.decodeIfPresent(String.self, forKey: .target)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        sets = try c.decodeIfPresent([WorkoutSet].self, forKey: .sets) ?? []
        imagePaths = try c.decodeIfPresent([String].self, forKey: .imagePaths) ?? []
        isCompleted = try c.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        isTimeBased = try c.decodeIfPresent(Bool.self, forKey: .isTimeBased) ?? false
    }
}

struct WorkoutDay: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var exercises: [Exercise] = []
}

struct Routine: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var description: String = ""
    var days: [WorkoutDay] = [] // Changed from exercises to days
    var isCustom: Bool = true
    var category: ProgramCategory? // Category for sample programs only
}

struct CompletedWorkout: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date
    var routineName: String
    var dayName: String? // Optional for backward compatibility
    var duration: TimeInterval? // Optional for backward compatibility
    var exercises: [Exercise]
}

struct PRRecord: Identifiable, Hashable {
    var id = UUID()
    var exerciseName: String
    var weight: Double
    var previousBest: Double

    var improvement: Double {
        weight - previousBest
    }
}

/// The saved state of a workout in progress, for restoring it after the app is
/// killed. `activeDay` is the session: the only copy edited during the workout.
struct ActiveWorkoutSession: Codable {
    var routineId: UUID
    var dayId: UUID
    var startTime: Date
    var activeDay: WorkoutDay
    /// Lets a workout be finished even if its routine was deleted. Nil in sessions
    /// saved by v1.2.
    var routineName: String? = nil
}

struct BodyStatLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date
    var value: Double
    var type: BodyStatType
}

enum BodyStatType: String, Codable, Hashable {
    case weight
    case bodyFat
}

enum UnitSystem: String, Codable {
    case imperial // lbs, in
    case metric   // kg, cm
}

struct UserProfile: Codable {
    var height: Double
    var age: Int
    var currentWeight: Double
    var currentBodyFat: Double
    var weightHistory: [BodyStatLog] = []
    var bodyFatHistory: [BodyStatLog] = []
    var goalWeight: Double?
    var unitSystem: UnitSystem = .imperial
    var hasOnboarded: Bool = false
    var tutorialProgress: TutorialProgress = TutorialProgress()
}

enum GraphRange: String, CaseIterable, Identifiable {
    case sevenDays = "7D"
    case thirtyDays = "30D"
    case ninetyDays = "90D"
    case oneYear = "1Y"
    case allTime = "All"
    
    var id: String { self.rawValue }
    
    var days: Int? {
        switch self {
        case .sevenDays: return 7
        case .thirtyDays: return 30
        case .ninetyDays: return 90
        case .oneYear: return 365
        case .allTime: return nil
        }
    }
}
