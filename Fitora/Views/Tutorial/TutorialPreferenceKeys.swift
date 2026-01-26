import SwiftUI

// MARK: - Simplified: Just track current step ID, no coordinates needed
struct TutorialStepPreferenceKey: PreferenceKey {
    typealias Value = String?

    static var defaultValue: String? = nil

    static func reduce(value: inout String?, nextValue: () -> String?) {
        value = nextValue()
    }
}
