import SwiftUI
import UserNotifications

struct RoutineDetailView: View {
    @ObservedObject var viewModel: TrainrViewModel
    let routineID: UUID
    let dayID: UUID
    
    @State private var showingAddExercise = false
    @State private var showingCopyAlert = false
    @State private var renamingExercise: Exercise?
    @State private var newName = ""
    @State private var showingTimerPopup = false
    @State private var countdownTime: TimeInterval = 60
    @State private var isTimerRunning = false
    @State private var countdownTimer: Timer?
    @Environment(\.presentationMode) var presentationMode
    
    private var routine: Routine? {
        viewModel.routines.first(where: { $0.id == routineID })
    }
    
    private var day: WorkoutDay? {
        routine?.days.first(where: { $0.id == dayID })
    }
    
    var body: some View {
        Group {
            if let routine = routine, let day = day {
                ZStack {
                    Color(UIColor.systemGroupedBackground).ignoresSafeArea()
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            // Header Section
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
                                        Alert(title: Text("Success"), message: Text("Program added to My Routines"), dismissButton: .default(Text("OK")))
                                    }
                                }
                            }
                            .padding(.top, 10)
                            
                            // Exercises List
                            LazyVStack(spacing: 24) {
                                ForEach(day.exercises.indices, id: \.self) { index in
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
                                            viewModel.deleteExercise(at: IndexSet(integer: index), from: day, in: routine)
                                        },
                                        onRename: {
                                            newName = day.exercises[index].name
                                            renamingExercise = day.exercises[index]
                                        }
                                    )
                                }
                            }
                            
                            // Action Buttons
                            if routine.isCustom {
                                VStack(spacing: 12) {
                                    if !viewModel.isWorkoutInProgress {
                                        Button(action: {
                                            viewModel.startWorkout(routine: routine, day: day)
                                        }) {
                                            HStack {
                                                Image(systemName: "play.circle.fill")
                                                Text("Start Workout")
                                            }
                                            .font(.headline)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 18)
                                            .background(LinearGradient(colors: [.blue, .blue.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .foregroundColor(.white)
                                            .cornerRadius(20)
                                            .shadow(color: .blue.opacity(0.2), radius: 10, x: 0, y: 5)
                                        }
                                    }
                                    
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
                                    
                                    if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == day.id {
                                        Button(action: {
                                            viewModel.finishWorkout()
                                            presentationMode.wrappedValue.dismiss()
                                        }) {
                                            Text("Finish Workout")
                                                .font(.headline)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 18)
                                                .background(LinearGradient(colors: [.green, .green.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .foregroundColor(.white)
                                                .cornerRadius(20)
                                                .shadow(color: .green.opacity(0.2), radius: 10, x: 0, y: 5)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.bottom, 30)
                            }
                        }
                    }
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
                .toolbar {
                    if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == day.id {
                        ToolbarItem(placement: .principal) {
                            HStack(spacing: 8) {
                                Image(systemName: "stopwatch")
                                    .foregroundColor(.blue)
                                Text(viewModel.formatTime(viewModel.elapsedTime))
                                    .font(.system(.body, design: .monospaced).bold())
                            }
                        }
                        
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button(action: { showingTimerPopup = true }) {
                                Image(systemName: "timer")
                                    .font(.headline)
                                    .foregroundColor(.blue)
                            }
                            .popover(isPresented: $showingTimerPopup) {
                                TimerPopupView(countdownTime: $countdownTime, isTimerRunning: $isTimerRunning, startTimer: startCountdown)
                                    .frame(width: 250, height: 300)
                            }
                        }
                        
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Finish") {
                                viewModel.finishWorkout()
                                presentationMode.wrappedValue.dismiss()
                            }
                            .font(.headline)
                            .foregroundColor(.green)
                        }
                    }
                }
            } else {
                Text("Routine not found")
                    .foregroundColor(.secondary)
            }
        }
        .onAppear {
            if viewModel.isWorkoutInProgress && viewModel.activeDay?.id == dayID {
                viewModel.isViewingActiveWorkout = true
            }
        }
        .onDisappear {
            viewModel.isViewingActiveWorkout = false
        }
    }
    
    private func startCountdown() {
        isTimerRunning = true
        countdownTimer?.invalidate()
        
        // Request notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in }
        
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if countdownTime > 0 {
                countdownTime -= 1
            } else {
                isTimerRunning = false
                countdownTimer?.invalidate()
                
                // Trigger notification
                sendTimerNotification()
                
                // Trigger haptic feedback
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            }
        }
    }
    
    private func sendTimerNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Rest Timer Complete"
        content.body = "Your rest period is over. Ready for the next set!"
        content.sound = .default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

struct TimerPopupView: View {
    @Binding var countdownTime: TimeInterval
    @Binding var isTimerRunning: Bool
    var startTimer: () -> Void
    @State private var customSeconds = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Rest Timer")
                .font(.headline)
            
            if isTimerRunning {
                Text(formatTime(countdownTime))
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .foregroundColor(.blue)
                
                Button("Stop") {
                    isTimerRunning = false
                }
                .foregroundColor(.red)
            } else {
                VStack(spacing: 12) {
                    // Display current time selection
                    Text("Selected: \(Int(countdownTime))s")
                        .font(.title2.bold())
                        .foregroundColor(.blue)
                    
                    Picker("Time", selection: $countdownTime) {
                        ForEach([30, 45, 60, 90, 120, 180], id: \.self) { time in
                            Text("\(Int(time))s").tag(TimeInterval(time))
                        }
                    }
                    .pickerStyle(WheelPickerStyle())
                    .frame(height: 100)
                    
                    HStack(spacing: 12) {
                        TextField("Custom (s)", text: $customSeconds)
                            .padding(10)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(10)
                            .keyboardType(.numberPad)
                            .frame(width: 120)
                            .focused($isFocused)
                        
                        Button(action: {
                            if let secs = Double(customSeconds) {
                                withAnimation {
                                    countdownTime = secs
                                    customSeconds = ""
                                    isFocused = false
                                }
                            }
                        }) {
                            Text("Set")
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color.blue)
                                .cornerRadius(10)
                        }
                    }
                }
                
                Button("Start Timer") {
                    startTimer()
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Stopwatch")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                HStack {
                    Image(systemName: "stopwatch")
                    Text("Running in background")
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
        }
        .padding()
    }
    
    private func formatTime(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

struct ExerciseCard: View {
    @ObservedObject var viewModel: TrainrViewModel
    var routine: Routine
    var day: WorkoutDay
    @Binding var exercise: Exercise
    var onUpdate: () -> Void
    var onDelete: () -> Void
    var onRename: () -> Void
    @State private var showingGallery = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            Button(action: { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { exercise.isExpanded.toggle() } }) {
                HStack(spacing: 12) {
                    // Completion Checkbox
                    if viewModel.isWorkoutInProgress {
                        Button(action: {
                            withAnimation {
                                viewModel.toggleExerciseCompletion(exerciseId: exercise.id)
                                exercise.isCompleted.toggle()
                            }
                        }) {
                            Image(systemName: exercise.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 24))
                                .foregroundColor(exercise.isCompleted ? .green : .secondary)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .transition(.move(edge: .leading).combined(with: .opacity))
                    }
                    
                    // Exercise Image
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
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.name)
                            .font(.system(.title3, design: .rounded).bold())
                            .foregroundColor(.primary)
                            .lineLimit(exercise.isExpanded ? nil : 1)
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
                    
                    Spacer()
                    
                    if routine.isCustom {
                        Button(action: onRename) {
                            Image(systemName: "pencil")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.blue.opacity(0.7))
                                .padding(8)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Circle())
                        }
                        
                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.red.opacity(0.7))
                                .padding(8)
                                .background(Color.red.opacity(0.1))
                                .clipShape(Circle())
                        }
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.secondary.opacity(0.5))
                        .rotationEffect(.degrees(exercise.isExpanded ? 90 : 0))
                }
                .padding(16)
                .background(Color(UIColor.secondarySystemGroupedBackground))
            }
            
            if exercise.isExpanded {
                VStack(spacing: 0) {
                    Divider().padding(.horizontal, 16)
                    
                    VStack(spacing: 16) {
                        // Sets
                        ForEach(exercise.sets.indices, id: \.self) { i in
                            InlineSetRow(
                                set: $exercise.sets[i],
                                index: i + 1,
                                weightUnit: viewModel.weightUnit,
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
                        
                        // Finish Exercise Button (during workout)
                        if viewModel.isWorkoutInProgress && !exercise.isCompleted {
                            Button(action: {
                                withAnimation {
                                    viewModel.toggleExerciseCompletion(exerciseId: exercise.id)
                                    exercise.isCompleted = true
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
                        
                        // Add Set Button
                        if routine.isCustom {
                            Button(action: {
                                withAnimation {
                                    let newSet = WorkoutSet(reps: 0, weight: 0, type: .working)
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
                    }
                    .padding(16)
                }
                .background(Color(UIColor.secondarySystemGroupedBackground))
            }
        }
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
        .sheet(isPresented: $showingGallery) {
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
    var onUpdate: () -> Void
    var calculate1RM: (Double, Int) -> Double
    var onDelete: (() -> Void)? = nil
    @State private var showingTypeInfo = false
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("SET \(index)")
                    .font(.system(size: 12, weight: .black))
                    .foregroundColor(.secondary)
                
                Spacer()
                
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
                
                Button(action: { showingTypeInfo = true }) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .alert(isPresented: $showingTypeInfo) {
                    Alert(
                        title: Text("Set Types"),
                        message: Text("Warm Up: Lighter weight to prepare.\nWorking Set: Choose a weight that's difficult but don't push to absolute failure.\nFailure Set: Choose the heaviest weight you can handle and push to absolute failure."),
                        dismissButton: .default(Text("Got it"))
                    )
                }
                if let onDelete = onDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.system(size: 14))
                            .foregroundColor(.red)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("WEIGHT")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        TextField("0", value: $set.weight, formatter: NumberFormatter())
                            .keyboardType(.decimalPad)
                            .font(.system(.body, design: .monospaced).bold())
                            .frame(width: 60)
                            .padding(10)
                            .background(Color(UIColor.systemBackground))
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                            .focused($isFocused)
                        Text(weightUnit)
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                            .fixedSize()
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("REPS")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        TextField("0", value: $set.reps, formatter: NumberFormatter())
                            .keyboardType(.numberPad)
                            .font(.system(.body, design: .monospaced).bold())
                            .frame(width: 60)
                            .padding(10)
                            .background(Color(UIColor.systemBackground))
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                            .focused($isFocused)
                        Text("reps")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                            .fixedSize()
                    }
                }
                
                if set.type == .failure && set.reps > 0 {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("EST. 1RM")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.green)
                        Text("\(Int(calculate1RM(set.weight, set.reps))) \(weightUnit)")
                            .font(.system(.subheadline, design: .rounded).bold())
                            .foregroundColor(.green)
                            .fixedSize()
                    }
                }
            }
            .onChange(of: set.weight) { _ in onUpdate() }
            .onChange(of: set.reps) { _ in onUpdate() }
            
            TextField("Add a note...", text: $set.notes)
                .font(.caption)
                .padding(10)
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(10)
                .focused($isFocused)
                .onChange(of: set.notes) { _ in onUpdate() }
        }
    }
    
    func typeColor(_ type: SetType) -> Color {
        switch type {
        case .warmUp: return .orange
        case .working: return .blue
        case .failure: return .red
        }
    }
}

