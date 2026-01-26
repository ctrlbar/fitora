import SwiftUI

struct TutorialOverlayView: View {
    @ObservedObject var viewModel: FitoraViewModel
    let currentStep: TutorialStep
    @Binding var selectedTab: Int
    let onNext: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void

    @State private var tooltipOffset: CGSize = .zero
    @State private var lastTooltipOffset: CGSize = .zero
    @State private var isMinimized: Bool = false

    private var isFirstStep: Bool {
        currentStep.id == "intro_welcome"
    }

    var body: some View {
        GeometryReader { geometry in
            Color.clear
                .allowsHitTesting(false)
                .overlay(
                    Group {
                        if isMinimized {
                            minimizedView
                        } else {
                            TooltipView(
                                viewModel: viewModel,
                                step: currentStep,
                                onNext: onNext,
                                onSkip: onSkip,
                                onBack: onBack,
                                isFirstStep: isFirstStep,
                                onMinimize: { withAnimation(.spring()) { isMinimized = true } }
                            )
                        }
                    }
                    .position(
                        x: geometry.size.width / 2 + tooltipOffset.width,
                        y: geometry.size.height - 150 + tooltipOffset.height
                    )
                    .gesture(
                        DragGesture(minimumDistance: 5)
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
                    .id(currentStep.id) // Force recreation on step change
                )
        }
        .onChange(of: currentStep.id) { _ in
            // Reset tooltip position and expand when step changes with animation
            withAnimation(.easeInOut(duration: 0.3)) {
                tooltipOffset = .zero
                lastTooltipOffset = .zero
                isMinimized = false
            }
        }
    }

    private var minimizedView: some View {
        HStack(spacing: 8) {
            Image(systemName: "questionmark.circle.fill")
                .font(.title3)
                .foregroundColor(.blue)
            Text("Tutorial")
                .font(.subheadline.bold())
                .foregroundColor(.primary)
            Button(action: {
                withAnimation(.spring()) {
                    isMinimized = false
                }
            }) {
                Image(systemName: "chevron.up.circle.fill")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(Color(uiColor: .systemBackground).opacity(0.6))
                .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
        )
        .overlay(
            Capsule()
                .strokeBorder(Color.blue.opacity(0.2), lineWidth: 1)
        )
    }
}
