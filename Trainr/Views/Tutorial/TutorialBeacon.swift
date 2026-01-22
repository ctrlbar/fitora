import SwiftUI

struct TutorialBeacon: ViewModifier {
    let isCurrentStep: Bool
    var arrowDirection: ArrowDirection = .down
    var showArrow: Bool = true
    var stepId: String = ""
    var yOffset: CGFloat? = nil // Optional override

    @State private var animate = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: arrowDirection == .down ? .top : .bottom) {
                if isCurrentStep && showArrow {
                    ZStack {
                        Circle()
                            .stroke(Color.orange, lineWidth: 2)
                            .frame(width: 38, height: 38)
                            .shadow(color: .orange.opacity(0.5), radius: 4, x: 0, y: 0)

                        Image(systemName: arrowDirection == .down ? "arrow.down" : "arrow.up")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.orange)
                    }
                    .offset(y: calculateOffset())
                    .zIndex(100) // Ensure beacon renders on top
                    .animation(
                        Animation.easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true),
                        value: animate
                    )
                    .onAppear {
                        animate = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            animate = true
                        }
                    }
                    .id("beacon_\(stepId)")  // Force view recreation on step change
                    .allowsHitTesting(false) // Ensure beacon doesn't block touches
                }
            }
    }

    private func calculateOffset() -> CGFloat {
        if let customOffset = yOffset {
            // Apply animation to custom offset
            let bobDistance: CGFloat = 6
            return customOffset + (animate ? -bobDistance : 0)
        } else {
            // Default animated offsets
            return arrowDirection == .down
                ? (animate ? -58 : -52)  // Above target, bobs up
                : (animate ? 58 : 52)     // Below target, bobs down
        }
    }
}

extension View {
    func tutorialBeacon(isCurrentStep: Bool, arrowDirection: ArrowDirection = .down, showArrow: Bool = true, stepId: String = "", yOffset: CGFloat? = nil) -> some View {
        self.modifier(TutorialBeacon(isCurrentStep: isCurrentStep, arrowDirection: arrowDirection, showArrow: showArrow, stepId: stepId, yOffset: yOffset))
    }
}
