import Foundation

// MARK: - Tutorial Section Enum
enum TutorialSection: String, Codable, CaseIterable {
    case introduction = "introduction"
    case programs = "programs"
    case exercises = "exercises"
    case workoutFlow = "workout_flow"
    case workoutSummary = "workout_summary"
    case calendar = "calendar"
    case settings = "settings"

    var displayName: String {
        switch self {
        case .introduction: return "Welcome"
        case .programs: return "Routines"
        case .exercises: return "Exercises"
        case .workoutFlow: return "Routines"
        case .workoutSummary: return "Routine Summary"
        case .calendar: return "Calendar"
        case .settings: return "Settings"
        }
    }
}

// MARK: - Tutorial Progress Tracking
struct TutorialProgress: Codable {
    var hasStartedTutorial: Bool = false
    var hasCompletedTutorial: Bool = false
    var currentSection: TutorialSection?
    var currentStepIndex: Int = 0
    var completedSections: Set<String> = []
    var hasSeenTutorialPrompt: Bool = false
}

// MARK: - Tooltip Position
enum TooltipPosition: String, Codable {
    case top
    case bottom
    case center
}

// MARK: - Arrow Direction
enum ArrowDirection: String, Codable {
    case down  // Arrow points down (sits above target)
    case up    // Arrow points up (sits below target)
}

// MARK: - Tutorial Step
struct TutorialStep: Identifiable, Codable, Hashable {
    let id: String
    let section: TutorialSection
    let title: String
    let message: String
    let targetViewID: String
    let tooltipPosition: TooltipPosition
    var showArrow: Bool = true
    var arrowDirection: ArrowDirection = .down
    var showNextButton: Bool = true
    var requiresAction: Bool = false  // If true, user must tap the target to proceed

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: TutorialStep, rhs: TutorialStep) -> Bool {
        lhs.id == rhs.id
    }
}
