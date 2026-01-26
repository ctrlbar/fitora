import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = FitoraViewModel()
    @State private var isActive = false
    @State private var opacity = 0.5
    @State private var size = 0.8
    @State private var showOnboarding = false
    @State private var overlayOffset = CGSize.zero
    @State private var lastOverlayOffset = CGSize.zero
    @State private var isOverlayMinimized = false
    @State private var showTutorialPrompt = false
    @State private var showSkipConfirmation = false
    @State private var selectedTab = 0
    @State private var splashMinimumTimePassed = false

    var body: some View {
        if isActive {
            if showOnboarding {
                onboardingContent
            } else {
                mainContent
            }
        } else {
            splashContent
        }
    }

    // MARK: - Extracted Subviews

    @ViewBuilder
    private var onboardingContent: some View {
        OnboardingView(viewModel: viewModel, isPresented: $showOnboarding)
            .onDisappear {
                if !viewModel.userProfile.tutorialProgress.hasSeenTutorialPrompt {
                    showTutorialPrompt = true
                }
            }
    }

    @ViewBuilder
    private var mainContent: some View {
        ZStack(alignment: .bottom) {
            mainTabView
            workoutOverlayView
            tutorialOverlayView
        }
        .onChange(of: viewModel.currentTutorialStep?.id) { _ in
            handleTutorialStepChange()
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $viewModel.showWorkoutSummary) {
            WorkoutSummaryView(viewModel: viewModel)
        }
        .onChange(of: viewModel.shouldShowTutorialPrompt) { shouldShow in
            if shouldShow {
                selectedTab = 0
                showTutorialPrompt = true
                viewModel.shouldShowTutorialPrompt = false
            }
        }
        .alert("Start Tutorial?", isPresented: $showTutorialPrompt) {
            Button("Start Tutorial") {
                viewModel.startTutorial()
            }
            Button("Maybe Later") {
                showSkipConfirmation = true
            }
        } message: {
            Text("Take a quick tour to learn how to use Fitora effectively.")
        }
        .alert("Tutorial Available in Settings", isPresented: $showSkipConfirmation) {
            Button("OK") {
                viewModel.skipTutorial()
            }
        } message: {
            Text("You can find the tutorial anytime in the Settings tab.")
        }
    }

    @ViewBuilder
    private var mainTabView: some View {
        TabView(selection: $selectedTab) {
            HomeView(viewModel: viewModel)
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(0)
                .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "home_tab", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")

            ExerciseListView(fitoraViewModel: viewModel)
                .tabItem { Label("Exercises", systemImage: "figure.strengthtraining.traditional") }
                .tag(1)
                .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "exercises_tab", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")

            LogView(viewModel: viewModel)
                .tabItem { Label("Log", systemImage: "calendar") }
                .tag(2)
                .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "log_tab", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")

            SettingsView(viewModel: viewModel)
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(3)
                .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "settings_tab", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
        }
        .accentColor(.blue)
    }

    @ViewBuilder
    private var workoutOverlayView: some View {
        if viewModel.isWorkoutInProgress && !viewModel.isViewingActiveWorkout {
            WorkoutOverlay(viewModel: viewModel, isMinimized: $isOverlayMinimized)
                .offset(overlayOffset)
                .padding(.bottom, 60)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            overlayOffset = CGSize(
                                width: lastOverlayOffset.width + value.translation.width,
                                height: lastOverlayOffset.height + value.translation.height
                            )
                        }
                        .onEnded { _ in
                            lastOverlayOffset = overlayOffset
                        }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var tutorialOverlayView: some View {
        if viewModel.isTutorialActive, let step = viewModel.currentTutorialStep {
            TutorialOverlayView(
                viewModel: viewModel,
                currentStep: step,
                selectedTab: $selectedTab,
                onNext: { viewModel.advanceTutorialStep() },
                onSkip: { viewModel.skipTutorial() },
                onBack: { viewModel.goBackTutorialStep() }
            )
        }
    }

    @ViewBuilder
    private var splashContent: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)

            VStack(spacing: 16) {
                Image("AppLogo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 250, height: 250)
                Text("Fitora")
                    .font(.custom("AvenirNext-Bold", size: 40))
                    .foregroundColor(.white)
            }
            .scaleEffect(size)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeIn(duration: 1.2)) {
                    self.size = 1.0
                    self.opacity = 1.0
                }
            }
        }
        .onAppear {
            // Ensure splash shows for at least 2 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                splashMinimumTimePassed = true
                transitionFromSplashIfReady()
            }
        }
        .onChange(of: viewModel.isDataLoaded) { loaded in
            if loaded {
                transitionFromSplashIfReady()
            }
        }
    }

    private func transitionFromSplashIfReady() {
        // Only transition if both conditions are met:
        // 1. Minimum splash time (2 seconds) has passed
        // 2. Data has finished loading
        guard splashMinimumTimePassed && viewModel.isDataLoaded && !isActive else { return }

        withAnimation {
            self.isActive = true
            if !viewModel.userProfile.hasOnboarded {
                self.showOnboarding = true
            }
        }
    }

    // MARK: - Helper Methods

    private func handleTutorialStepChange() {
        guard let step = viewModel.currentTutorialStep else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            switch step.targetViewID {
            case "exercise_search", "create_custom_exercise_button":
                selectedTab = 1
            case "calendar_view", "add_manual_workout_button":
                selectedTab = 2
            case "update_stats_section", "weight_graph", "app_maintenance_section":
                selectedTab = 3
            case "home_header", "my_programs_text", "sample_programs_button", "sample_programs_list",
                 "new_program_button", "active_program_text", "start_workout_button":
                selectedTab = 0
            default:
                break
            }
        }
    }
}

struct OnboardingView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(spacing: 40) {
            Text("Welcome to Fitora")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Choose your preferred unit system")
                .font(.headline)
            
            HStack(spacing: 20) {
                Button(action: {
                    viewModel.setUnitSystem(.metric)
                    viewModel.completeOnboarding()
                    isPresented = false
                }) {
                    VStack {
                        Text("Metric")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("kg / cm")
                            .font(.caption)
                    }
                    .frame(width: 120, height: 120)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.blue, lineWidth: 2)
                    )
                }
                
                Button(action: {
                    viewModel.setUnitSystem(.imperial)
                    viewModel.completeOnboarding()
                    isPresented = false
                }) {
                    VStack {
                        Text("Imperial")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("lbs / in")
                            .font(.caption)
                    }
                    .frame(width: 120, height: 120)
                    .background(Color.orange.opacity(0.2))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.orange, lineWidth: 2)
                    )
                }
            }
        }
        .padding()
    }
}

struct WorkoutOverlay: View {
    @ObservedObject var viewModel: FitoraViewModel
    @Binding var isMinimized: Bool
    
    var body: some View {
        Group {
            if isMinimized {
                minimizedView
            } else {
                fullView
            }
        }
        .background(
            RoundedRectangle(cornerRadius: isMinimized ? 30 : 20)
                .fill(Color(UIColor.secondarySystemBackground))
                .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
        )
        .padding(.horizontal, 16)
    }
    
    private var fullView: some View {
        HStack(spacing: 16) {
            Button(action: { withAnimation(.spring()) { isMinimized = true } }) {
                Image(systemName: "minus.circle.fill")
                    .foregroundColor(.secondary)
                    .font(.title3)
            }
            
            HStack(spacing: 8) {
                Image(systemName: "stopwatch.fill")
                    .foregroundColor(.blue)
                Text(viewModel.formatTime(viewModel.elapsedTime))
                    .font(.system(.body, design: .monospaced).bold())
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Active Routine")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(viewModel.activeDay?.name ?? "Routine")
                    .font(.caption.bold())
                    .lineLimit(1)
            }
            
            Spacer()
            
            Button(action: {
                withAnimation {
                    viewModel.finishWorkout()
                }
            }) {
                Text("Finish")
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.green)
                    .cornerRadius(12)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
    
    private var minimizedView: some View {
        HStack(spacing: 12) {
            Button(action: { withAnimation(.spring()) { isMinimized = false } }) {
                Image(systemName: "plus.circle.fill")
                    .foregroundColor(.blue)
                    .font(.title3)
            }
            
            HStack(spacing: 4) {
                Image(systemName: "stopwatch.fill")
                    .foregroundColor(.blue)
                    .font(.caption)
                Text(viewModel.formatTime(viewModel.elapsedTime))
                    .font(.system(.caption, design: .monospaced).bold())
            }
            
            Button(action: {
                withAnimation {
                    viewModel.finishWorkout()
                }
            }) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title3)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}
