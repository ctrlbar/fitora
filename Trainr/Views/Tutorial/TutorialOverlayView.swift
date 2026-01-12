import SwiftUI

struct TutorialOverlayView: View {
    @ObservedObject var viewModel: TrainrViewModel
    let currentStep: TutorialStep
    @Binding var selectedTab: Int
    let onNext: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void

    @State private var tooltipOffset: CGSize = .zero
    @State private var lastTooltipOffset: CGSize = .zero

    private var isFirstStep: Bool {
        currentStep.id == "intro_welcome"
    }

    var body: some View {
        GeometryReader { geometry in
            Color.clear
                .allowsHitTesting(false)
                .overlay(
                    TooltipView(
                        step: currentStep,
                        onNext: onNext,
                        onSkip: onSkip,
                        onBack: onBack,
                        isFirstStep: isFirstStep
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                tooltipOffset = CGSize(
                                    width: lastTooltipOffset.width + value.translation.width,
                                    height: lastTooltipOffset.height + value.translation.height
                                )
                            }
                            .onEnded { _ in
                                lastTooltipOffset = tooltipOffset
                            }
                    )
                    .position(
                        x: geometry.size.width / 2 + tooltipOffset.width,
                        y: geometry.size.height - 150 + tooltipOffset.height
                    )
                )
        }
        .onChange(of: currentStep.id) { _ in
            // Reset tooltip position when step changes
            tooltipOffset = .zero
            lastTooltipOffset = .zero
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.3), value: currentStep.id)
    }
}
