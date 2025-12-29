import Foundation

enum SetType: String, CaseIterable, Codable, Identifiable {
    case warmUp = "Warm Up"
    case working = "Working Set"
    case failure = "Failure Set"
    
    var id: String { self.rawValue }
}

struct WorkoutSet: Identifiable, Codable, Hashable {
    var id = UUID()
    var reps: Int
    var weight: Double
    var type: SetType
    var isCompleted: Bool = false
    var notes: String = ""
}

struct Exercise: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var category: String
    var target: String?
    var notes: String = ""
    var sets: [WorkoutSet] = []
    var isExpanded: Bool = false // Default to false for V5
    var imagePaths: [String] = [] // New field for ExerciseDB integration
    var isCompleted: Bool = false
    
    enum CodingKeys: String, CodingKey {
        case id, name, category, target, notes, sets, isExpanded, imagePaths
    }
    
    init(id: UUID = UUID(), name: String, category: String, target: String? = nil, notes: String = "", sets: [WorkoutSet] = [], isExpanded: Bool = false, imagePaths: [String] = []) {
        self.id = id
        self.name = name
        self.category = category
        self.target = target
        self.notes = notes
        self.sets = sets
        self.isExpanded = isExpanded
        self.imagePaths = imagePaths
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
}

struct CompletedWorkout: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var routineName: String
    var dayName: String? // Optional for backward compatibility
    var duration: TimeInterval? // Optional for backward compatibility
    var exercises: [Exercise]
}

struct BodyStatLog: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var value: Double
    var type: BodyStatType
}

enum BodyStatType: String, Codable {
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
}
