import SwiftUI
import UIKit

struct TooltipView: View {
    @ObservedObject var viewModel: FitoraViewModel
    let step: TutorialStep
    let onNext: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void
    let isFirstStep: Bool
    let onMinimize: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top) {
                Text(step.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                HStack(spacing: 12) {
                    Button(action: onMinimize) {
                        Image(systemName: "minus")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.secondary)
                            .accessibilityLabel("Minimize Tip")
                    }
                    Button(action: onSkip) {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.secondary)
                            .accessibilityLabel("Skip Tutorial")
                    }
                }
            }

            // Message
            Text(step.message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            // Interactive hint
            if shouldShowInteractiveHint {
                HStack(spacing: 4) {
                    Image(systemName: "hand.tap.fill")
                        .font(.caption)
                    Text("Try interacting with the feature")
                        .font(.caption)
                        .italic()
                }
                .foregroundColor(.blue.opacity(0.7))
            }

            // Navigation
            HStack {
                if !isFirstStep {
                    Button(action: onBack) {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(.subheadline)
                        .foregroundColor(.blue.opacity(0.8))
                    }
                }

                Spacer()

                if shouldShowNextButton {
                    Button(action: onNext) {
                        Text(isLastStep ? "Finish" : "Next")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .cornerRadius(20)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: 300)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 8)
        )
    }

    private var shouldShowInteractiveHint: Bool {
        // Only show hint for specific steps with highlight boxes
        let stepsWithHint: Set<String> = [
            "rest_timer_button"
        ]
        return stepsWithHint.contains(step.targetViewID)
    }

    private var shouldShowNextButton: Bool {
        // For the programs_sample_add step, only show next button if user has any custom program
        if step.id == "programs_sample_add" {
            return viewModel.routines.contains { $0.isCustom }
        }
        return step.showNextButton
    }

    private var isLastStep: Bool {
        step.id == "tutorial_complete"
    }
}
