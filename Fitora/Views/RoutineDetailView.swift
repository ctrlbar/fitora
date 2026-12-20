import SwiftUI
import UserNotifications
import UIKit

struct RoutineDetailView: View {
    @ObservedObject var viewModel: FitoraViewModel
    let routineID: UUID
    let dayID: UUID
    
    @State private var showingAddExercise = false
    @State private var showingCopyAlert = false
    @State private var renamingExercise: Exercise?
    @State private var newName = ""
    @State private var showingTimerPopup = false
    @State private var draggingExerciseID: UUID?
    @State private var hoverTargetIndex: Int?
    @State private var scrollToTop: Bool = false
    @State private var confirmingDiscard = false
    @Environment(\.presentationMode) var presentationMode
    
    private var routine: Routine? {
        viewModel.routines.first(where: { $0.id == routineID })
    }
    
    /// The day shown. During its workout this is the session, the only copy that
    /// workout edits; otherwise it's the routine template's day.
    private var day: WorkoutDay? {
        if viewModel.isWorkoutDay(dayID) { return viewModel.activeDay }
        return routine?.days.first(where: { $0.id == dayID })
    }
    
    var body: some View {
        Group {
            if let routine = routine, let day = day {
                mainContent(routine: routine, day: day)
            } else {
                Text("Routine not found")
                    .foregroundColor(.secondary)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }

            // Centered stopwatch (only shows during active workout)
            if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == dayID {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Image(systemName: "stopwatch.fill")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.blue)

                        WorkoutClockText(startDate: viewModel.workoutStartTime)
                            .font(.system(size: 16, weight: .semibold, design: .monospaced))
                            .foregroundColor(.primary)
                    }
                    .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "workout_stopwatch", arrowDirection: viewModel.currentTutorialStep?.arrowDirection ?? .down, showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                }
            }

            // Rest timer button (only shows during active workout)
            if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == dayID {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        withAnimation {
                            showingTimerPopup = true
                        }
                    }) {
                        RestTimerToolbarLabel()
                    }
                    .accessibilityLabel("Rest Timer")
                }
            }
        }
        .onAppear {
            if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == dayID {
                viewModel.isViewingActiveWorkout = true
            }

            // Advance tutorial when user enters the workout detail view (finding the day)
            if viewModel.currentTutorialStep?.id == "workout_intro" {
                viewModel.advanceTutorialStep()
            }
        }
        .onDisappear {
            viewModel.isViewingActiveWorkout = false
        }
    }
    
    @ViewBuilder
    private func mainContent(routine: Routine, day: WorkoutDay) -> some View {
        ZStack {
            Color(UIColor.systemGroupedBackground).ignoresSafeArea()
                .overlay(alignment: .topTrailing) {
                    // Floating beacon for Rest Timer (to avoid navbar clipping)
                    if viewModel.currentTutorialStep?.targetViewID == "rest_timer_button" {
                        Color.clear
                            .frame(width: 44, height: 44)
                            .tutorialBeacon(
                                isCurrentStep: true,
                                arrowDirection: .up, // Arrow points UP toward the rest timer button
                                showArrow: viewModel.currentTutorialStep?.showArrow ?? true,
                                stepId: viewModel.currentTutorialStep?.id ?? "",
                                yOffset: -55 // Position arrow just below the rest timer button
                            )
                            .padding(.trailing, 16)
                            .allowsHitTesting(false)
                    }
                }
            
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(spacing: 24) {
                        Color.clear
                            .frame(height: 1)
                            .id("routineDetailTop")
                        headerSection(routine: routine)
                        exercisesList(routine: routine, day: day)
                        actionButtons(routine: routine, day: day)
                    }
                }
                .onChange(of: scrollToTop) { shouldScroll in
                    if shouldScroll {
                        withAnimation {
                            scrollProxy.scrollTo("routineDetailTop", anchor: .top)
                        }
                        scrollToTop = false
                    }
                }
            }
            
            timerOverlay()
        }
        .navigationTitle(day.name)
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingAddExercise) {
            AddExerciseView(viewModel: viewModel, routineID: routine.id, dayID: day.id, isPresented: $showingAddExercise) {
                // Refresh handled by view model observation
            }
        }
        .sheet(item: $renamingExercise) { exercise in
            RenameSheet(title: "Rename Exercise", name: $newName) {
                viewModel.renameExercise(exercise, in: day, of: routine, to: newName)
            }
        }
    }

    @ViewBuilder
    private func headerSection(routine: Routine) -> some View {
        VStack(spacing: 8) {
            if !routine.isCustom && !routine.description.isEmpty {
                Text(routine.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            if !routine.isCustom {
                Button(action: {
                    viewModel.copyRoutine(routine)
                    showingCopyAlert = true
                }) {
                    HStack {
                        Image(systemName: "doc.on.doc.fill")
                        Text("Add to My Routines")
                    }
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 32)
                    .background(LinearGradient(colors: [.blue, .blue.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(16)
                    .shadow(color: .blue.opacity(0.3), radius: 10, x: 0, y: 5)
                }
                .padding(.top, 8)
                .alert(isPresented: $showingCopyAlert) {
                    Alert(title: Text("Success"), message: Text("Routine added to My Routines"), dismissButton: .default(Text("OK")))
                }
            }
        }
        .padding(.top, 10)
    }
    
    @ViewBuilder
    private func exercisesList(routine: Routine, day: WorkoutDay) -> some View {
        LazyVStack(spacing: 8) {
            ForEach(day.exercises.indices, id: \.self) { i in
                // Drop target before each item to allow inserting above while hovering
                Color.clear.frame(height: 1)
                    .onDrop(of: ["public.text"], isTargeted: Binding(get: { hoverTargetIndex == i }, set: { hovering in
                        if hovering {
                            hoverTargetIndex = i
                            if let dragging = draggingExerciseID {
                                if let from = day.exercises.firstIndex(where: { $0.id == dragging }), from != i {
                                    DispatchQueue.main.async {
                                        viewModel.moveExercise(in: routine, day: day, from: from, to: i)
                                    }
                                }
                            }
                        } else {
                            if hoverTargetIndex == i { hoverTargetIndex = nil }
                        }
                    })) { _ in
                        return true
                    }

                let exercise = day.exercises[i]
                exerciseCardWithDragDrop(exercise: exercise, routine: routine, day: day)
            }

            if routine.isCustom {
                dropTargetAtEnd(routine: routine, day: day)
            }
        }
    }
    
    @ViewBuilder
    private func exerciseCardWithDragDrop(exercise: Exercise, routine: Routine, day: WorkoutDay) -> some View {
        let index = day.exercises.firstIndex(where: { $0.id == exercise.id }) ?? 0
        
        ExerciseCard(
            viewModel: viewModel,
            routine: routine,
            day: day,
            exercise: Binding(
                get: { day.exercises[index] },
                set: { viewModel.updateExercise($0, in: day, of: routine) }
            ),
            onUpdate: {
                // Handled by binding set
            },
            onDelete: {
                viewModel.deleteExercise(day.exercises[index], from: day, in: routine)
            },
            onRename: {
                newName = day.exercises[index].name
                renamingExercise = day.exercises[index]
            }
        )
        .onDrag {
            draggingExerciseID = exercise.id
            return NSItemProvider(object: exercise.id.uuidString as NSString)
        }
        .onDrop(of: ["public.text"], isTargeted: nil) { providers in
            handleExerciseDrop(providers: providers, targetIndex: index, day: day, routine: routine)
        }
    }
    
    @ViewBuilder
    private func dropTargetAtEnd(routine: Routine, day: WorkoutDay) -> some View {
        Color.clear.frame(height: 1)
            .onDrop(of: ["public.text"], isTargeted: nil) { providers in
                if let provider = providers.first {
                    _ = provider.loadObject(ofClass: NSString.self) { ns, _ in
                        if let nsString = ns as? NSString, let idStr = nsString as String?, let uuid = UUID(uuidString: idStr) {
                            DispatchQueue.main.async {
                                if let from = day.exercises.firstIndex(where: { $0.id == uuid }) {
                                    viewModel.moveExercise(in: routine, day: day, from: from, to: day.exercises.count - 1)
                                }
                            }
                        }
                    }
                    return true
                }
                return false
            }
    }
    
    @ViewBuilder
    private func actionButtons(routine: Routine, day: WorkoutDay) -> some View {
        if routine.isCustom {
            VStack(spacing: 12) {
                if !viewModel.isWorkoutInProgress {
                    startWorkoutButton(routine: routine, day: day)
                }
                
                addExerciseButton()
                
                if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == day.id {
                    finishWorkoutButton()
                    discardWorkoutButton()
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 30)
        }
    }
    
    @ViewBuilder
    private func startWorkoutButton(routine: Routine, day: WorkoutDay) -> some View {
        Button(action: {
            viewModel.startWorkout(routine: routine, day: day)
            // Scroll to top to show the timer
            scrollToTop = true
            // Advance tutorial when user starts workout
            if viewModel.currentTutorialStep?.id == "workout_find_button" {
                viewModel.advanceTutorialStep()
            }
        }) {
            HStack {
                Image(systemName: "play.circle.fill")
                Text("Start Routine")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(LinearGradient(colors: [.blue, .blue.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .foregroundColor(.white)
            .cornerRadius(20)
            .shadow(color: .blue.opacity(0.2), radius: 10, x: 0, y: 5)
        }
        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "start_workout_button", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
    }
    
    @ViewBuilder
    private func addExerciseButton() -> some View {
        Button(action: { showingAddExercise = true }) {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("Add Exercise")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color.blue.opacity(0.1))
            .foregroundColor(.blue)
            .cornerRadius(20)
        }
    }
    
    @ViewBuilder
    private func finishWorkoutButton() -> some View {
        Button(action: {
            // Advance tutorial when user finishes workout
            if viewModel.currentTutorialStep?.id == "workout_finish" {
                viewModel.advanceTutorialStep()
            }
            viewModel.finishWorkout()
            presentationMode.wrappedValue.dismiss()
        }) {
            Text("Finish Routine")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(LinearGradient(colors: [.green, .green.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .foregroundColor(.white)
                .cornerRadius(20)
                .shadow(color: .green.opacity(0.2), radius: 10, x: 0, y: 5)
        }
        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "finish_workout_button", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
    }
    
    /// Ends the workout without logging it (L3: there used to be no way out but
    /// Finish). The routine keeps its plan from before the workout.
    @ViewBuilder
    private func discardWorkoutButton() -> some View {
        Button(role: .destructive, action: { confirmingDiscard = true }) {
            Text("Discard Workout")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .confirmationDialog("Discard this workout?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button("Discard Workout", role: .destructive) {
                viewModel.cancelWorkout()
                presentationMode.wrappedValue.dismiss()
            }
            Button("Keep Going", role: .cancel) {}
        } message: {
            Text("Nothing from it will be logged, and the routine keeps the values it had before you started.")
        }
    }

    @ViewBuilder
    private func timerOverlay() -> some View {
        if showingTimerPopup {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { withAnimation { showingTimerPopup = false } }
            ZStack {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation { showingTimerPopup = false } }

                VStack {
                    TimerPopupView()
                        .frame(width: 320)
                        .padding()
                        .background(Color(UIColor.systemBackground))
                        .cornerRadius(16)
                        .shadow(radius: 20)
                }
                .transition(.scale)
            }
        }
    }
    
    private func handleExerciseDrop(providers: [NSItemProvider], targetIndex: Int, day: WorkoutDay, routine: Routine) -> Bool {
        if let provider = providers.first {
            _ = provider.loadObject(ofClass: NSString.self) { ns, _ in
                if let nsString = ns as? NSString, let idStr = nsString as String?, let uuid = UUID(uuidString: idStr) {
                    DispatchQueue.main.async {
                        if let from = day.exercises.firstIndex(where: { $0.id == uuid }) {
                            viewModel.moveExercise(in: routine, day: day, from: from, to: targetIndex)
                        }
                    }
                }
            }
            return true
        }
        return false
    }

}

/// The rest timer button's label: the countdown while running, else an icon.
/// A separate view so the timer's updates redraw only this label.
struct RestTimerToolbarLabel: View {
    @EnvironmentObject private var restTimer: RestTimer

    var body: some View {
        content
            .accessibilityValue(restTimer.isRunning ? "\(Int(restTimer.remaining.rounded(.up))) seconds left" : "Not running")
    }

    @ViewBuilder
    private var content: some View {
        if restTimer.isRunning {
            HStack(spacing: 6) {
                Image(systemName: "timer")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.orange)
                Text(TimeFormat.countdown(restTimer.remaining))
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                    .foregroundColor(.orange)
            }
        } else {
            Image(systemName: "timer")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.blue)
        }
    }
}

struct TimerPopupView: View {
    @EnvironmentObject private var restTimer: RestTimer

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("Rest Timer")
                    .font(.headline)
                Spacer()
            }

            Text(TimeFormat.countdown(restTimer.remaining))
                .font(.system(size: 44, weight: .bold, design: .monospaced))
                .foregroundColor(.blue)

            presetButtons()
            incrementButtons()
            controlButtons()
        }
        .padding()
    }

    @ViewBuilder
    private func presetButtons() -> some View {
        HStack(spacing: 10) {
            ForEach([15,30,45,60,90], id: \.self) { t in
                Button(action: { restTimer.setDuration(TimeInterval(t)) }) {
                    Text("\(t)s")
                        .padding(8)
                        .frame(minWidth: 44)
                        .background(Color(UIColor.tertiarySystemBackground))
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    @ViewBuilder
    private func incrementButtons() -> some View {
        HStack(spacing: 12) {
            Button(action: { restTimer.adjust(by: -5) }) {
                Image(systemName: "minus.circle.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                    .accessibilityLabel("Subtract 5 Seconds")
            }
            Button(action: { restTimer.adjust(by: 5) }) {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                    .accessibilityLabel("Add 5 Seconds")
            }
        }
    }

    @ViewBuilder
    private func controlButtons() -> some View {
        HStack(spacing: 12) {
            if restTimer.isRunning {
                Button(action: { restTimer.stop() }) {
                    Text("Stop")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            } else {
                Button(action: { restTimer.start() }) {
                    Text("Start")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            }

            Button(action: { restTimer.reset() }) {
                Text("Reset")
                    .frame(width: 80)
                    .padding()
                    .background(Color(UIColor.tertiarySystemBackground))
                    .cornerRadius(10)
            }
        }
    }
}

struct ExerciseCard: View {
    @ObservedObject var viewModel: FitoraViewModel
    var routine: Routine
    var day: WorkoutDay
    @Binding var exercise: Exercise
    var onUpdate: () -> Void
    var onDelete: () -> Void
    var onRename: () -> Void
    @State private var showingGallery = false
    /// View-only state: whether the sets are shown. Starts collapsed each time the
    /// screen appears. (It used to be stored in the saved `Exercise`, issue M4.)
    @State private var isExpanded = false

    /// Whether this card belongs to the workout in progress (only then can it be checked off).
    private var isInWorkout: Bool { viewModel.isWorkoutDay(day.id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerButton()
            
            if isExpanded {
                expandedContent()
            }
        }
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
        .sheet(isPresented: $showingGallery) {
            imageGallery()
        }
    }
    
    @ViewBuilder
    private func headerButton() -> some View {
        Button(action: { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { isExpanded.toggle() } }) {
            HStack(spacing: 12) {
                if isInWorkout {
                    completionCheckbox()
                }
                
                exerciseImage()
                exerciseInfo()
                Spacer()
                
                if routine.isCustom {
                    actionButtons()
                }
                
                chevronIcon()
            }
            .padding(16)
            .background(Color(UIColor.secondarySystemGroupedBackground))
        }
        // VoiceOver reads the card as one element, so the checkbox and the menu
        // inside it can't be reached on their own (M8). Offer them as actions
        // (swipe up or down with VoiceOver on).
        .accessibilityHint(isExpanded ? "Hides the sets" : "Shows the sets")
        .accessibilityActions {
            if isInWorkout {
                Button(exercise.isCompleted ? "Mark Not Done" : "Mark Done") {
                    viewModel.toggleExerciseCompletion(exerciseId: exercise.id)
                }
            }
            if routine.isCustom {
                Button("Rename", action: onRename)
                Button("Delete", action: onDelete)
            }
        }
    }
    
    @ViewBuilder
    private func completionCheckbox() -> some View {
        Button(action: {
            withAnimation {
                viewModel.toggleExerciseCompletion(exerciseId: exercise.id)
            }
        }) {
            Image(systemName: exercise.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 24))
                .foregroundColor(exercise.isCompleted ? .green : .secondary)
        }
        .accessibilityLabel("\(exercise.name) done")
        .accessibilityValue(exercise.isCompleted ? "Checked" : "Not checked")
        .buttonStyle(PlainButtonStyle())
        .transition(.move(edge: .leading).combined(with: .opacity))
        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "exercise_checkbox", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
    }
    
    @ViewBuilder
    private func exerciseImage() -> some View {
        Button(action: { showingGallery = true }) {
            ZStack {
                if let firstPath = exercise.imagePaths.first,
                   let encodedPath = firstPath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
                   let url = URL(string: "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/\(encodedPath)") {
                    CachedAsyncImage(url: url) {
                        Color.blue.opacity(0.1)
                    }
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.blue.opacity(0.1))
                        .frame(width: 50, height: 50)
                    Image(systemName: muscleIcon(for: exercise.target ?? exercise.category))
                        .foregroundColor(.blue)
                        .font(.system(size: 24, weight: .semibold))
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    @ViewBuilder
    private func exerciseInfo() -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(exercise.name)
                .font(.system(.title3, design: .rounded).bold())
                .foregroundColor(.primary)
                .lineLimit(isExpanded ? nil : 1)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
            
            Text(exercise.target ?? exercise.category)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(Color.blue.opacity(0.1))
                .foregroundColor(.blue)
                .cornerRadius(6)
        }
    }
    
    @ViewBuilder
    private func actionButtons() -> some View {
        Menu {
            Button(action: onRename) {
                Label("Rename", systemImage: "pencil")
            }
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.secondary)
                .padding(8)
                .background(Color(UIColor.tertiarySystemFill))
                .clipShape(Circle())
        }
        .accessibilityLabel("\(exercise.name) options")
    }
    
    @ViewBuilder
    private func chevronIcon() -> some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.secondary.opacity(0.5))
            .rotationEffect(.degrees(isExpanded ? 90 : 0))
    }
    
    @ViewBuilder
    private func expandedContent() -> some View {
        VStack(spacing: 0) {
            Divider().padding(.horizontal, 16)
            
            VStack(spacing: 16) {
                setsList()
                
                if isInWorkout && !exercise.isCompleted {
                    finishExerciseButton()
                }
                
                if routine.isCustom {
                    addSetButton()
                }
            }
            .padding(16)
        }
        .background(Color(UIColor.secondarySystemGroupedBackground))
    }
    
    @ViewBuilder
    private func setsList() -> some View {
        VStack(spacing: 0) {
            ForEach(exercise.sets.indices, id: \.self) { i in
                InlineSetRow(
                    set: $exercise.sets[i],
                    index: i + 1,
                    weightUnit: exercise.isTimeBased ? "s" : viewModel.weightUnit,
                    isTimeBased: exercise.isTimeBased,
                    showBlankIfZero: !routine.isCustom,
                    onUpdate: onUpdate,
                    calculate1RM: viewModel.calculate1RM,
                    onDelete: routine.isCustom ? {
                        withAnimation {
                            exercise.sets.remove(at: i)
                            onUpdate()
                        }
                    } : nil
                )
                if i < exercise.sets.count - 1 {
                    Divider().opacity(0.5)
                }
            }
        }
        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "exercise_sets", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
    }
    
    @ViewBuilder
    private func finishExerciseButton() -> some View {
        Button(action: {
            withAnimation {
                viewModel.setExerciseCompleted(exerciseId: exercise.id, true)
            }
        }) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                Text("Finish Exercise")
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient(colors: [.green, .green.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .cornerRadius(16)
            .shadow(color: .green.opacity(0.2), radius: 8, x: 0, y: 4)
        }
    }
    
    @ViewBuilder
    private func addSetButton() -> some View {
        Button(action: {
            withAnimation {
                let newSet = WorkoutSet(reps: 0, weight: nil, type: .working)
                exercise.sets.append(newSet)
                onUpdate()
            }
        }) {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("Add Set")
            }
            .font(.subheadline.bold())
            .foregroundColor(.blue)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.blue.opacity(0.05))
            .cornerRadius(12)
        }
    }
    
    @ViewBuilder
    private func imageGallery() -> some View {
        NavigationView {
            TabView {
                ForEach(exercise.imagePaths, id: \.self) { path in
                    if let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
                       let url = URL(string: "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/\(encodedPath)") {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .padding()
                        } placeholder: {
                            ProgressView()
                        }
                    }
                }
            }
            .tabViewStyle(.page)
            .navigationTitle(exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { showingGallery = false }
                }
            }
        }
    }
    
    func muscleIcon(for target: String) -> String {
        let t = target.lowercased()
        if t.contains("chest") { return "figure.strengthtraining.traditional" }
        if t.contains("back") || t.contains("lats") { return "figure.rower" }
        if t.contains("shoulder") || t.contains("delt") { return "figure.arms.open" }
        if t.contains("leg") || t.contains("quad") || t.contains("hamstring") || t.contains("glute") || t.contains("squat") { return "figure.walk" }
        if t.contains("bicep") || t.contains("tricep") || t.contains("arm") { return "figure.strengthtraining.functional" }
        if t.contains("core") || t.contains("abs") { return "figure.core.training" }
        return "figure.strengthtraining.traditional"
    }
}

struct InlineSetRow: View {
    @Binding var set: WorkoutSet
    let index: Int
    let weightUnit: String
    let isTimeBased: Bool
    let showBlankIfZero: Bool
    var onUpdate: () -> Void
    var calculate1RM: (Double, Int) -> Double
    var onDelete: (() -> Void)? = nil
    @State private var showingTypeInfo = false
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case weight, reps, notes
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            setHeader()
            weightAndRepsFields()
            notesField()
        }
        
    }
    
    @ViewBuilder
    private func setHeader() -> some View {
        HStack {
            Text("SET \(index)")
                .font(.system(size: 12, weight: .black))
                .foregroundColor(.secondary)

            Spacer()

            setTypeMenu()
            infoButton()

            if let onDelete = onDelete {
                deleteButton(action: onDelete)
            }
        }
    }
    
    @ViewBuilder
    private func setTypeMenu() -> some View {
        Menu {
            Picker("Type", selection: $set.type) {
                ForEach(SetType.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(set.type.rawValue)
                    .font(.caption.bold())
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(typeColor(set.type).opacity(0.1))
            .foregroundColor(typeColor(set.type))
            .cornerRadius(8)
        }
        .onChange(of: set.type) { _ in onUpdate() }
    }
    
    @ViewBuilder
    private func infoButton() -> some View {
        Button(action: { showingTypeInfo = true }) {
            Image(systemName: "info.circle")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .accessibilityLabel("Set Type Info")
        }
        .alert(isPresented: $showingTypeInfo) {
            Alert(
                title: Text("Set Types"),
                message: Text("""
Warm-Up Set
A lighter set done to prepare muscles and joints before heavier lifts.

Working Set
A set performed at your target weight and reps to build strength or muscle.

Failure Set
A set continued until you cannot complete another rep with proper form.
"""),
                dismissButton: .default(Text("Got it"))
            )
        }
    }
    
    @ViewBuilder
    private func deleteButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "trash")
                .font(.system(size: 14))
                .foregroundColor(.red)
                .accessibilityLabel("Delete Set")
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    @ViewBuilder
    private func weightAndRepsFields() -> some View {
        HStack(spacing: 12) {
            weightField()
            if !isTimeBased {
                repsField()
            }

            if !isTimeBased && set.type == .failure && set.reps > 0 {
                oneRMDisplay()
            }
        }
    }
    
    @ViewBuilder
    private func weightField() -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(isTimeBased ? "TIME" : "WEIGHT")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
            HStack(spacing: 4) {
                TextField(showBlankIfZero ? "" : "0", text: Binding<String>(
                    get: {
                        guard let weight = set.weight else { return "" }
                        if showBlankIfZero && weight == 0 { return "" }
                        if floor(weight) == weight { return String(Int(weight)) }
                        return String(weight)
                    },
                    set: { new in
                        if let v = Double(new) {
                            set.weight = v
                        } else if new.isEmpty {
                            set.weight = nil
                        }
                        onUpdate()
                    }
                ))
                .keyboardType(.decimalPad)
                .font(.system(.body, design: .monospaced).bold())
                .frame(width: 60)
                .padding(10)
                .background(Color(UIColor.systemBackground))
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                .focused($focusedField, equals: .weight)
                Text(isTimeBased ? "s" : weightUnit)
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                    .fixedSize()
            }
        }
    }
    
    @ViewBuilder
    private func repsField() -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("REPS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
            HStack(spacing: 4) {
                TextField("0", text: Binding<String>(
                    get: { String(set.reps) },
                    set: { new in
                        if let v = Int(new) { set.reps = v } else if new.isEmpty { set.reps = 0 }
                        onUpdate()
                    }
                ))
                .keyboardType(.numberPad)
                .font(.system(.body, design: .monospaced).bold())
                .frame(width: 60)
                .padding(10)
                .background(Color(UIColor.systemBackground))
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                .focused($focusedField, equals: .reps)
                Text("reps")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                    .fixedSize()
            }
        }
    }
    
    @ViewBuilder
    private func oneRMDisplay() -> some View {
        Spacer()
        VStack(alignment: .trailing, spacing: 4) {
            Text("EST. 1RM")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.green)
            Text("\(Int(calculate1RM(set.weight ?? 0, set.reps))) \(weightUnit)")
                .font(.system(.subheadline, design: .rounded).bold())
                .foregroundColor(.green)
                .fixedSize()
        }
    }
    
    @ViewBuilder
    private func notesField() -> some View {
        TextField("Add a note...", text: $set.notes)
            .font(.caption)
            .padding(10)
            .background(Color.secondary.opacity(0.05))
            .cornerRadius(10)
            .focused($focusedField, equals: .notes)
            .onChange(of: set.notes) { _ in onUpdate() }
    }
    
    
    
    

    private func typeColor(_ type: SetType) -> Color {
        switch type {
        case .warmUp: return .orange
        case .working: return .blue
        case .failure: return .red
        }
    }
}
