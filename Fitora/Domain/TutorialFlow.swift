import Foundation

/// The tutorial's step-by-step navigation, as mutations of the saved progress.
///
/// The progress is stored in `UserProfile.tutorialProgress`, so it is saved with
/// the profile; the view model calls these and then saves. Keeping the rules
/// here (instead of in a separate tutorial object) avoids a second copy of the
/// progress that would have to be kept in sync with the profile.
extension TutorialProgress {

    /// The step to show now, or nil when no tutorial is running.
    var currentStep: TutorialStep? {
        guard let section = currentSection else { return nil }
        let steps = TutorialData.steps(for: section)
        return steps.indices.contains(currentStepIndex) ? steps[currentStepIndex] : nil
    }

    var isActive: Bool { hasStartedTutorial && !hasCompletedTutorial }

    mutating func start() {
        hasStartedTutorial = true
        hasSeenTutorialPrompt = true
        currentSection = TutorialSection.allCases.first
        currentStepIndex = 0
    }

    /// Next step; at a section's last step, the next section's first step;
    /// after the last section, the tutorial is complete.
    mutating func advance() {
        guard let section = currentSection else { return }
        if currentStepIndex < TutorialData.steps(for: section).count - 1 {
            currentStepIndex += 1
            return
        }
        completedSections.insert(section.rawValue)
        if let next = Self.section(after: section) {
            currentSection = next
            currentStepIndex = 0
        } else {
            hasCompletedTutorial = true
            currentSection = nil
        }
    }

    /// Previous step; at a section's first step, the previous section's last
    /// step; at the very first step, stays put.
    mutating func goBack() {
        guard let section = currentSection else { return }
        if currentStepIndex > 0 {
            currentStepIndex -= 1
        } else if let previous = Self.section(before: section) {
            currentSection = previous
            currentStepIndex = max(0, TutorialData.steps(for: previous).count - 1)
        }
    }

    mutating func skip() {
        hasCompletedTutorial = true
        hasSeenTutorialPrompt = true
        currentSection = nil
    }

    private static func section(after section: TutorialSection) -> TutorialSection? {
        let all = TutorialSection.allCases
        guard let i = all.firstIndex(of: section), i + 1 < all.count else { return nil }
        return all[i + 1]
    }

    private static func section(before section: TutorialSection) -> TutorialSection? {
        let all = TutorialSection.allCases
        guard let i = all.firstIndex(of: section), i > 0 else { return nil }
        return all[i - 1]
    }
}
