import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @EnvironmentObject private var restTimer: RestTimer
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
    @Environment(\.scenePhase) private var scenePhase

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
            .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var mainContent: some View {
        ZStack(alignment: .bottom) {
            mainTabView
            workoutOverlayView
            tutorialOverlayView
        }
        .overlay(alignment: .top) {
            if restTimer.showCompletionBanner {
                restTimerBanner
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1000)
            }
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                restTimer.tick() // catch up on time that passed in the background
            }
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

    private var restTimerBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "timer")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.white)

            Text("Rest Complete!")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color.green)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
        .padding(.top, 60)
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
    @State private var currentStep = 0
    @State private var weightInput = ""
    @State private var heightInput = ""
    @State private var feetInput = ""
    @State private var inchesInput = ""
    @State private var ageInput = ""
    @FocusState private var focusedField: OnboardingField?

    enum OnboardingField {
        case weight, height, feet, inches, age
    }

    var body: some View {
        ZStack {
            Color(UIColor.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 30) {
                if currentStep == 0 {
                    unitSystemStep
                } else {
                    statsStep
                }
            }
            .padding()
        }
        .animation(.easeInOut, value: currentStep)
    }

    private var unitSystemStep: some View {
        VStack(spacing: 40) {
            Spacer()

            VStack(spacing: 12) {
                Text("Welcome to Fitora")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Choose your preferred unit system")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 16) {
                Button(action: {
                    viewModel.setUnitSystem(.metric)
                    withAnimation { currentStep = 1 }
                }) {
                    VStack(spacing: 8) {
                        Text("Metric")
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text("kg / cm")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .foregroundColor(.primary)
                    .frame(width: 140, height: 100)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.blue.opacity(0.5), lineWidth: 1)
                    )
                }

                Button(action: {
                    viewModel.setUnitSystem(.imperial)
                    withAnimation { currentStep = 1 }
                }) {
                    VStack(spacing: 8) {
                        Text("Imperial")
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text("lbs / ft")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .foregroundColor(.primary)
                    .frame(width: 140, height: 100)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.blue.opacity(0.5), lineWidth: 1)
                    )
                }
            }

            Spacer()
            Spacer()
        }
    }

    private var statsStep: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Text("Your Stats")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("This helps track your fitness progress")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 20)

            VStack(spacing: 16) {
                // Weight
                VStack(alignment: .leading, spacing: 6) {
                    Text("Weight (\(viewModel.weightUnit))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    TextField(viewModel.userProfile.unitSystem == .metric ? "e.g. 70" : "e.g. 154", text: $weightInput)
                        .keyboardType(.decimalPad)
                        .padding()
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                        .focused($focusedField, equals: .weight)
                }

                // Height
                VStack(alignment: .leading, spacing: 6) {
                    Text("Height (\(viewModel.userProfile.unitSystem == .metric ? "cm" : "ft / in"))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    if viewModel.userProfile.unitSystem == .metric {
                        TextField("e.g. 175", text: $heightInput)
                            .keyboardType(.decimalPad)
                            .padding()
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(12)
                            .focused($focusedField, equals: .height)
                    } else {
                        HStack(spacing: 12) {
                            TextField("Feet", text: $feetInput)
                                .keyboardType(.numberPad)
                                .padding()
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(12)
                                .focused($focusedField, equals: .feet)

                            TextField("Inches", text: $inchesInput)
                                .keyboardType(.numberPad)
                                .padding()
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(12)
                                .focused($focusedField, equals: .inches)
                        }
                    }
                }

                // Age
                VStack(alignment: .leading, spacing: 6) {
                    Text("Age")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    TextField("e.g. 25", text: $ageInput)
                        .keyboardType(.numberPad)
                        .padding()
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                        .focused($focusedField, equals: .age)
                }
            }

            Spacer()

            VStack(spacing: 12) {
                Button(action: saveAndComplete) {
                    Text("Get Started")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(canContinue ? Color.blue : Color.gray.opacity(0.5))
                        .cornerRadius(14)
                }
                .disabled(!canContinue)

                Button(action: skipStats) {
                    Text("Skip for now")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.bottom, 20)
        }
    }

    private var canContinue: Bool {
        guard let _ = Double(weightInput),
              let _ = Int(ageInput) else { return false }

        if viewModel.userProfile.unitSystem == .metric {
            return Double(heightInput) != nil
        } else {
            return Int(feetInput) != nil && Int(inchesInput) != nil
        }
    }

    private func saveAndComplete() {
        guard let weight = Double(weightInput),
              let age = Int(ageInput) else { return }

        let height: Double
        if viewModel.userProfile.unitSystem == .metric {
            height = Double(heightInput) ?? 170
        } else {
            let feet = Int(feetInput) ?? 5
            let inches = Int(inchesInput) ?? 9
            height = viewModel.cmFromFeetInches(feet: feet, inches: inches)
        }

        viewModel.updateUserStats(height: height, age: age, weight: weight, bodyFat: 0)
        viewModel.completeOnboarding()
        isPresented = false
    }

    private func skipStats() {
        viewModel.completeOnboarding()
        isPresented = false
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
                    .accessibilityLabel("Minimize Workout Bar")
            }
            
            HStack(spacing: 8) {
                Image(systemName: "stopwatch.fill")
                    .foregroundColor(.blue)
                WorkoutClockText(startDate: viewModel.workoutStartTime)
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
                    .accessibilityLabel("Expand Workout Bar")
            }
            
            HStack(spacing: 4) {
                Image(systemName: "stopwatch.fill")
                    .foregroundColor(.blue)
                    .font(.caption)
                WorkoutClockText(startDate: viewModel.workoutStartTime)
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
