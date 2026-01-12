import SwiftUI

struct TooltipView: View {
    let step: TutorialStep
    let onNext: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void
    let isFirstStep: Bool

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                // Drag handle indicator
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(Color.secondary.opacity(0.3))
                        .frame(width: 36, height: 5)
                    Spacer()
                }
                .padding(.top, 4)

                HStack {
                    Text(step.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                    Button(action: onSkip) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.title3)
                    }
                }

                Text(step.message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                // Interactive hint - only show when there's a real feature highlighted
                if shouldShowInteractiveHint {
                    HStack(spacing: 4) {
                        Image(systemName: "hand.tap.fill")
                            .font(.caption2)
                            .foregroundColor(.blue.opacity(0.7))
                        Text("Try interacting with the highlighted feature")
                            .font(.caption2)
                            .foregroundColor(.blue.opacity(0.7))
                            .italic()
                    }
                    .padding(.vertical, 4)
                }

                HStack {
                    if !isFirstStep {
                        Button(action: onBack) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.left")
                                Text("Back")
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }

                    Spacer()

                    if step.showNextButton {
                        Button(action: onNext) {
                            HStack(spacing: 6) {
                                Text(isLastStep ? "Finish!" : "Next")
                                Image(systemName: "arrow.right")
                            }
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .cornerRadius(20)
                        }
                    }
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(UIColor.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(Color.blue.opacity(0.3), lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(0.4), radius: 25, x: 0, y: 10)
            )
        }
        .frame(maxWidth: 300)
        .padding()
    }

    private var shouldShowInteractiveHint: Bool {
        // Only show hint for specific steps with highlight boxes
        let stepsWithHint: Set<String> = [
            "rest_timer_button"
        ]
        return stepsWithHint.contains(step.targetViewID)
    }

    private var isLastStep: Bool {
        step.id == "tutorial_complete"
    }
}
