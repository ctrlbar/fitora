import SwiftUI
import Combine
import UserNotifications

class FitoraViewModel: ObservableObject {
    @Published var routines: [Routine] = []
    @Published var workoutHistory: [CompletedWorkout] = []
    @Published var userProfile: UserProfile = UserProfile(height: 175, age: 25, currentWeight: 70, currentBodyFat: 15)
    @Published var customExercises: [Exercise] = []

    // Global Workout State
    @Published var isWorkoutInProgress = false
    @Published var workoutStartTime: Date?
    @Published var activeRoutineId: UUID?
    @Published var activeDay: WorkoutDay?
    /// The routine the workout in progress belongs to. Kept separately from
    /// `activeRoutineId` (the routine selected on Home, which the user can change
    /// mid-workout), and with its name, so the workout can still be logged if the
    /// routine is deleted mid-workout (M1).
    private var workoutRoutineId: UUID?
    private var activeWorkoutRoutineName: String?

    var activeRoutine: Routine? {
        guard let id = activeRoutineId else { return nil }
        return routines.first(where: { $0.id == id })
    }
    @Published var elapsedTime: TimeInterval = 0
    @Published var isViewingActiveWorkout = false
    @Published var lastCompletedWorkout: CompletedWorkout?
    @Published var lastPRRecords: [PRRecord] = []
    @Published var showWorkoutSummary = false
    @Published var isDataLoaded = false
    @Published var shouldShowTutorialPrompt = false

    // Rest Timer State (global so it works across views)
    @Published var restTimerCountdown: TimeInterval = 60
    @Published var isRestTimerRunning = false
    @Published var showRestTimerBanner = false
    var restTimerEndDate: Date?
    private var restTimer: Timer?

    private var workoutTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    /// Where all app data is stored. The app uses Application Support/Fitora;
    /// tests pass a store in a temporary folder.
    private let store: FileStore
    /// Where v1.2 kept its data. Read once, to import it into `store`.
    private let legacyDefaults: UserDefaults
    /// Small app-wide values (active routine, sample version), saved as one file.
    private var appState = AppState()

    
    var weightUnit: String {
        userProfile.unitSystem == .imperial ? "lbs" : "kg"
    }
    
    var heightUnit: String {
        userProfile.unitSystem == .imperial ? "ft/in" : "cm"
    }
    
    func formatHeight(_ cm: Double) -> String {
        if userProfile.unitSystem == .metric {
            return "\(Int(cm)) cm"
        } else {
            let totalInches = cm / 2.54
            let feet = Int(totalInches) / 12
            let inches = Int(totalInches) % 12
            return "\(feet)' \(inches)\""
        }
    }
    
    func cmFromFeetInches(feet: Int, inches: Int) -> Double {
        let totalInches = Double(feet * 12 + inches)
        return totalInches * 2.54
    }
    
    func formatTime(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    // MARK: - Rest Timer Functions

    func startRestTimer() {
        isRestTimerRunning = true
        restTimer?.invalidate()

        // Store the end time for background restoration
        restTimerEndDate = Date().addingTimeInterval(restTimerCountdown)

        // Request permission and schedule background notification
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            if granted {
                DispatchQueue.main.async {
                    self?.scheduleRestTimerNotification(in: self?.restTimerCountdown ?? 60)
                }
            }
        }

        restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.restTimerCountdown > 0 {
                self.restTimerCountdown -= 1
            } else {
                self.restTimerCompleted()
            }
        }
    }

    func stopRestTimer() {
        isRestTimerRunning = false
        restTimer?.invalidate()
        restTimer = nil
        restTimerEndDate = nil
        cancelRestTimerNotification()
    }

    func restTimerCompleted() {
        isRestTimerRunning = false
        restTimer?.invalidate()
        restTimer = nil
        restTimerEndDate = nil
        cancelRestTimerNotification()

        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        // Show banner
        withAnimation {
            showRestTimerBanner = true
        }

        // Auto-dismiss after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            withAnimation {
                self?.showRestTimerBanner = false
            }
        }
    }

    func restoreRestTimerFromBackground() {
        guard let endDate = restTimerEndDate else { return }

        let remaining = endDate.timeIntervalSinceNow

        if remaining <= 0 {
            // Timer completed while in background
            restTimerCompleted()
        } else {
            // Update countdown to remaining time
            restTimerCountdown = remaining

            // Restart display timer if needed
            if restTimer == nil {
                isRestTimerRunning = true
                restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                    guard let self = self else { return }
                    if self.restTimerCountdown > 0 {
                        self.restTimerCountdown -= 1
                    } else {
                        self.restTimerCompleted()
                    }
                }
            }
        }
    }

    private func scheduleRestTimerNotification(in seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = "Rest Timer Complete"
        content.body = "Your rest period is over. Ready for the next set!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(seconds, 1), repeats: false)
        let request = UNNotificationRequest(identifier: "restTimer", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func cancelRestTimerNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["restTimer"])
    }

    init(store: FileStore = .appDefault(), legacyDefaults: UserDefaults = .standard) {
        self.store = store
        self.legacyDefaults = legacyDefaults
        loadData()
        setupAppLifecycleObservers()
    }

    private func setupAppLifecycleObservers() {
        NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
            .sink { [weak self] _ in
                self?.saveActiveWorkout()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                self?.saveActiveWorkout()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)
            .sink { [weak self] _ in
                self?.saveActiveWorkout()
            }
            .store(in: &cancellables)
    }
    
    func refreshSamplePrograms() {
        replaceSampleRoutinesWithBundled()
        saveRoutines()
    }

    /// The version of the bundled sample programs. Increment it when they change,
    /// so existing installs pick up the new versions.
    private static let currentSampleVersion = 71

    /// Replaces the stored sample routines with the bundled ones, keeping custom
    /// routines in their place after the samples. Sample IDs are stable, so an
    /// up-to-date sample keeps its ID. Returns old sample IDs mapped to the new
    /// ID of the sample with the same name, so references can follow.
    @discardableResult
    private func replaceSampleRoutinesWithBundled() -> [UUID: UUID] {
        let bundled = ExerciseData.sampleRoutines
        var newIDs: [UUID: UUID] = [:]
        for old in routines where !old.isCustom {
            if let replacement = bundled.first(where: { $0.name == old.name }) {
                newIDs[old.id] = replacement.id
            }
        }
        routines = bundled + routines.filter { $0.isCustom }
        return newIDs
    }

    /// Whether the stored samples should be replaced with the bundled ones: the
    /// sample version changed, or the stored samples don't match the bundled
    /// IDs (missing, added, or saved by a version that used random IDs).
    private func storedSamplesNeedRefresh() -> Bool {
        if appState.sampleProgramsVersion < Self.currentSampleVersion {
            return true
        }
        let storedIDs = routines.filter { !$0.isCustom }.map(\.id)
        return storedIDs != ExerciseData.sampleRoutines.map(\.id)
    }

    // MARK: - Active Routine
    func setActiveRoutine(_ routine: Routine?) {
        activeRoutineId = routine?.id
        appState.activeRoutineId = routine?.id
        saveAppState()
    }
    
    // MARK: - Onboarding
    func completeOnboarding() {
        userProfile.hasOnboarded = true
        saveProfile()
    }
    
    // MARK: - Routines (Programs)
    func addRoutine(name: String, description: String = "") {
        let newRoutine = Routine(name: name, description: description, days: [], isCustom: true)
        routines.append(newRoutine)
        saveRoutines()
    }
    
    func addDay(to routine: Routine, name: String) {
        if let index = routines.firstIndex(where: { $0.id == routine.id }) {
            let newDay = WorkoutDay(name: name, exercises: [])
            routines[index].days.append(newDay)
            saveRoutines()
        }
    }

    // MARK: - Custom Exercises
    func addCustomExercise(_ exercise: Exercise) {
        customExercises.append(exercise)
        saveCustomExercises()
    }

    func deleteCustomExercise(at offsets: IndexSet) {
        customExercises.remove(atOffsets: offsets)
        saveCustomExercises()
    }

    func deleteCustomExercise(_ exercise: Exercise) {
        customExercises.removeAll { $0.id == exercise.id }
        saveCustomExercises()
    }

    private func saveCustomExercises() {
        store.save(customExercises, to: StoreFile.customExercises)
    }
    
    func copyRoutine(_ routine: Routine) {
        var newRoutine = routine
        newRoutine.id = UUID()
        newRoutine.name = "My " + routine.name
        newRoutine.isCustom = true
        // Deep copy days and exercises
        newRoutine.days = routine.days.map { day in
            var newDay = day
            newDay.id = UUID()
            newDay.exercises = day.exercises.map { exercise in
                var newEx = exercise
                newEx.id = UUID()
                newEx.sets = exercise.sets.map { set in
                    var newSet = set
                    newSet.id = UUID()
                    return newSet
                }
                return newEx
            }
            return newDay
        }
        routines.append(newRoutine)
        saveRoutines()
    }
    
    func deleteRoutine(at offsets: IndexSet) {
        routines.remove(atOffsets: offsets)
        saveRoutines()
    }

    func deleteRoutine(_ routine: Routine) {
        if let index = routines.firstIndex(where: { $0.id == routine.id }) {
            routines.remove(at: index)
            saveRoutines()
        }
    }

    func renameRoutine(_ routine: Routine, to newName: String) {
        if let index = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[index].name = newName
            saveRoutines()
        }
    }
    
    func deleteDay(at offsets: IndexSet, from routine: Routine) {
        if let index = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[index].days.remove(atOffsets: offsets)
            saveRoutines()
        }
    }
    
    func renameDay(_ day: WorkoutDay, in routine: Routine, to newName: String) {
        if let rIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dIndex = routines[rIndex].days.firstIndex(where: { $0.id == day.id }) {
            routines[rIndex].days[dIndex].name = newName
            saveRoutines()
        }
    }
    
    // MARK: - Exercises
    // MARK: - Editing a day's exercises
    //
    // During a workout, the workout session (`activeDay`) is the only copy of that
    // day that gets edited. The routine template is updated once, when the workout
    // finishes. Before Stage 2, the screen edited the template while finish logged
    // the session, so two copies drifted apart (issue C1). Every edit below goes
    // through `editDay`, which picks the right copy.

    /// Applies `change` to the session if `dayID` is the day being worked out,
    /// otherwise to that day in the routine template, then saves.
    private func editDay(_ dayID: UUID, in routineID: UUID, _ change: (inout WorkoutDay) -> Void) {
        if isWorkoutInProgress, var session = activeDay, session.id == dayID {
            change(&session)
            activeDay = session
            saveActiveWorkout()
        } else if let rIndex = routines.firstIndex(where: { $0.id == routineID }),
                  let dIndex = routines[rIndex].days.firstIndex(where: { $0.id == dayID }) {
            change(&routines[rIndex].days[dIndex])
            saveRoutines()
        }
    }

    /// Whether `dayID` is the day of the workout in progress.
    func isWorkoutDay(_ dayID: UUID) -> Bool {
        isWorkoutInProgress && activeDay?.id == dayID
    }

    func addExercise(to day: WorkoutDay, in routine: Routine, exercise: Exercise) {
        editDay(day.id, in: routine.id) { $0.exercises.append(exercise) }
    }

    func updateExercise(_ exercise: Exercise, in day: WorkoutDay, of routine: Routine) {
        editDay(day.id, in: routine.id) { day in
            if let index = day.exercises.firstIndex(where: { $0.id == exercise.id }) {
                day.exercises[index] = exercise
            }
        }
    }

    func deleteExercise(_ exercise: Exercise, from day: WorkoutDay, in routine: Routine) {
        editDay(day.id, in: routine.id) { day in
            day.exercises.removeAll { $0.id == exercise.id }
        }
    }

    func renameExercise(_ exercise: Exercise, in day: WorkoutDay, of routine: Routine, to newName: String) {
        editDay(day.id, in: routine.id) { day in
            if let index = day.exercises.firstIndex(where: { $0.id == exercise.id }) {
                day.exercises[index].name = newName
            }
        }
    }

    func moveExercise(in routine: Routine, day: WorkoutDay, from: Int, to: Int) {
        editDay(day.id, in: routine.id) { day in
            guard from != to, from >= 0, to >= 0, from < day.exercises.count, to <= day.exercises.count else { return }
            let item = day.exercises.remove(at: from)
            day.exercises.insert(item, at: min(to, day.exercises.count))
        }
    }

    func calculate1RM(weight: Double, reps: Int) -> Double {
        if reps == 0 { return 0 }
        if reps == 1 { return weight }
        return weight * (1 + Double(reps) / 30.0)
    }
    
    // MARK: - History & Stats
    func startWorkout(routine: Routine, day: WorkoutDay) {
        isWorkoutInProgress = true
        workoutRoutineId = routine.id
        activeWorkoutRoutineName = routine.name
        lastPRRecords = [] // PRs belong to the previous workout's summary
        // Starting a routine makes it the active routine on Home, and that choice
        // is saved, so it is still shown after a relaunch (L4).
        setActiveRoutine(routine)

        // The session starts as a copy of the template's current day (its values
        // are last session's, which pre-fills the fields), with nothing checked.
        let template = routines.first(where: { $0.id == routine.id })?.days.first(where: { $0.id == day.id }) ?? day
        activeDay = Self.clearingCompletion(template)

        workoutStartTime = Date()
        elapsedTime = 0
        isViewingActiveWorkout = true

        workoutTimer?.invalidate()
        workoutTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self, let start = self.workoutStartTime else { return }
            self.elapsedTime = Date().timeIntervalSince(start)
        }

        saveActiveWorkout()
    }
    
    func toggleExerciseCompletion(exerciseId: UUID) {
        guard let index = activeDay?.exercises.firstIndex(where: { $0.id == exerciseId }) else { return }
        activeDay?.exercises[index].isCompleted.toggle()
        saveActiveWorkout()
    }

    func setExerciseCompleted(exerciseId: UUID, _ isCompleted: Bool) {
        guard let index = activeDay?.exercises.firstIndex(where: { $0.id == exerciseId }) else { return }
        activeDay?.exercises[index].isCompleted = isCompleted
        saveActiveWorkout()
    }

    /// `day` with every exercise and set unchecked.
    private static func clearingCompletion(_ day: WorkoutDay) -> WorkoutDay {
        var day = day
        for e in day.exercises.indices {
            day.exercises[e].isCompleted = false
            for s in day.exercises[e].sets.indices {
                day.exercises[e].sets[s].isCompleted = false
            }
        }
        return day
    }
    
    func finishWorkout() {
        let routineIndex = routines.firstIndex(where: { $0.id == workoutRoutineId })
        guard let day = activeDay,
              let routineName = routineIndex.map({ routines[$0].name }) ?? activeWorkoutRoutineName else {
            resetWorkoutState()
            return
        }

        // Filter only completed exercises
        let completedExercises = day.exercises.filter { $0.isCompleted }

        // Detect PRs for completed exercises
        var prExercises: [PRRecord] = []
        print("🔍 PR Detection: Checking \(completedExercises.count) completed exercises")

        for exercise in completedExercises {
            print("  📝 Exercise: \(exercise.name)")

            // Skip time-based exercises (cardio)
            guard !exercise.isTimeBased else {
                print("    ⏭️  Skipped (time-based)")
                continue
            }

            let maxWeight = exercise.sets.compactMap { $0.weight }.max() ?? 0
            print("    ⚖️  Max weight this workout: \(maxWeight)")

            if maxWeight > 0 {
                let (isPR, previousBest) = checkForPersonalRecord(exerciseName: exercise.name, newWeight: maxWeight)
                print("    📊 Previous best: \(previousBest ?? 0), Is PR: \(isPR)")

                if isPR, let previous = previousBest {
                    print("    🎉 PR DETECTED!")
                    prExercises.append(PRRecord(
                        exerciseName: exercise.name,
                        weight: maxWeight,
                        previousBest: previous
                    ))
                }
            }
        }

        print("✅ Total PRs detected: \(prExercises.count)")

        // Store PRs for display in summary
        lastPRRecords = prExercises

        let completed = CompletedWorkout(
            date: Date(),
            routineName: routineName,
            dayName: day.name,
            duration: elapsedTime,
            exercises: completedExercises
        )

        // Always append. This used to replace a same-day entry without a duration
        // (meant for duplicates from a sync path that never ran), which deleted
        // manual entries from the Log tab, and a near-duplicate from the last 10
        // seconds, which deleted a real workout (M3).
        workoutHistory.append(completed)
        saveHistory()

        // The session becomes the routine's plan for next time: its values pre-fill
        // the next workout, and exercises added, removed or reordered stick.
        if let rIndex = routineIndex,
           let dIndex = routines[rIndex].days.firstIndex(where: { $0.id == day.id }) {
            routines[rIndex].days[dIndex] = Self.clearingCompletion(day)
            saveRoutines()
        }

        lastCompletedWorkout = completed
        showWorkoutSummary = true

        resetWorkoutState()
    }

    func cancelWorkout() {
        resetWorkoutState()
    }
    
    private func resetWorkoutState() {
        workoutTimer?.invalidate()
        workoutTimer = nil
        isWorkoutInProgress = false
        workoutStartTime = nil
        activeDay = nil
        elapsedTime = 0
        isViewingActiveWorkout = false
        workoutRoutineId = nil
        activeWorkoutRoutineName = nil
        // lastPRRecords is deliberately NOT cleared here: finishWorkout() calls this
        // right after detecting PRs, and the summary sheet reads them afterward (H1).
        // They are cleared when the next workout starts.
        clearActiveWorkout()
    }
    
    func addManualWorkout(date: Date, routineName: String, dayName: String) {
        let completed = CompletedWorkout(date: date, routineName: routineName, dayName: dayName, exercises: [])
        workoutHistory.append(completed)
        saveHistory()
    }
    
    func deleteWorkout(at index: Int) {
        guard index >= 0 && index < workoutHistory.count else { return }
        workoutHistory.remove(at: index)
        saveHistory()
    }
    
    func deleteWorkout(_ workout: CompletedWorkout) {
        workoutHistory.removeAll { $0.id == workout.id }
        saveHistory()
    }
    
    func getExerciseHistory(name: String) -> [(Date, Double)] {
        var history: [(Date, Double)] = []
        for workout in workoutHistory {
            if let exercise = workout.exercises.first(where: { $0.name == name }) {
                let maxWeight = exercise.sets.compactMap { $0.weight }.max() ?? 0
                if maxWeight > 0 {
                    history.append((workout.date, maxWeight))
                }
            }
        }
        return history.sorted { $0.0 < $1.0 }
    }

    private func checkForPersonalRecord(exerciseName: String, newWeight: Double) -> (isPR: Bool, previousBest: Double?) {
        let history = getExerciseHistory(name: exerciseName)
        print("      🔎 History for '\(exerciseName)': \(history.count) workouts")

        // Only show PR if user has previously logged this exercise
        guard !history.isEmpty else {
            print("      ❌ No history - first time doing this exercise")
            return (false, nil)  // First time doing this exercise, don't show PR
        }

        // Get all historical max weights and find the overall best
        let allMaxWeights = history.map { $0.1 }
        let previousMax = allMaxWeights.max() ?? 0
        print("      📈 Historical weights: \(allMaxWeights)")
        print("      🏆 Previous max: \(previousMax), New weight: \(newWeight)")

        let isPR = newWeight > previousMax

        return (isPR, previousMax > 0 ? previousMax : nil)
    }

    func deleteHistoryItem(at offsets: IndexSet, for exerciseName: String) {
        let history = getExerciseHistory(name: exerciseName)
        let itemsToDelete = offsets.map { history[$0] }
        
        for item in itemsToDelete {
            if let index = workoutHistory.firstIndex(where: { $0.date == item.0 }) {
                if let exerciseIndex = workoutHistory[index].exercises.firstIndex(where: { $0.name == exerciseName }) {
                    workoutHistory[index].exercises.remove(at: exerciseIndex)
                    if workoutHistory[index].exercises.isEmpty {
                        workoutHistory.remove(at: index)
                    }
                }
            }
        }
        saveHistory()
    }
    
    func updateHistoryItem(oldDate: Date, newDate: Date, newWeight: Double, for exerciseName: String) {
        // Find all workouts that match the old date and contain the exercise
        let calendar = Calendar.current
        for index in workoutHistory.indices {
            if calendar.isDate(workoutHistory[index].date, inSameDayAs: oldDate) {
                if let exerciseIndex = workoutHistory[index].exercises.firstIndex(where: { $0.name == exerciseName }) {
                    // Update weight for all sets in that exercise
                    for setIndex in workoutHistory[index].exercises[exerciseIndex].sets.indices {
                        workoutHistory[index].exercises[exerciseIndex].sets[setIndex].weight = newWeight
                    }
                    // Also update the date of the workout itself if it changed
                    workoutHistory[index].date = newDate
                }
            }
        }
        saveHistory()
    }

    func addHistoryItem(date: Date, exerciseName: String, weight: Double) {
        // Create a minimal Exercise with one set to represent the logged weight
        let newSet = WorkoutSet(reps: 0, weight: weight, type: .working)
        let newExercise = Exercise(name: exerciseName, category: "", sets: [newSet])
        let completed = CompletedWorkout(date: date, routineName: "Manual", dayName: nil, duration: nil, exercises: [newExercise])
        workoutHistory.append(completed)
        // Keep history sorted by date
        workoutHistory.sort { $0.date < $1.date }
        saveHistory()
    }
    
    // MARK: - Profile
    func updateUserStats(height: Double, age: Int, weight: Double, bodyFat: Double) {
        userProfile.height = height
        userProfile.age = age
        userProfile.currentWeight = weight
        userProfile.currentBodyFat = bodyFat
        
        let weightLog = BodyStatLog(date: Date(), value: weight, type: .weight)
        let fatLog = BodyStatLog(date: Date(), value: bodyFat, type: .bodyFat)
        
        userProfile.weightHistory.append(weightLog)
        userProfile.bodyFatHistory.append(fatLog)
        
        saveProfile()
    }
    
    func updateWeightLog(at index: Int, newValue: Double, newDate: Date? = nil) {
        guard index >= 0 && index < userProfile.weightHistory.count else { return }
        userProfile.weightHistory[index].value = newValue
        if let date = newDate {
            userProfile.weightHistory[index].date = date
        }
        // Re-sort history by date to keep graphs correct
        userProfile.weightHistory.sort { $0.date < $1.date }
        
        if let last = userProfile.weightHistory.last {
            userProfile.currentWeight = last.value
        }
        saveProfile()
    }
    
    func deleteWeightLog(at offsets: IndexSet) {
        userProfile.weightHistory.remove(atOffsets: offsets)
        if let last = userProfile.weightHistory.last {
            userProfile.currentWeight = last.value
        }
        saveProfile()
    }
    
    /// Switches kg/lbs and converts every stored weight to the new unit (H3).
    func setUnitSystem(_ system: UnitSystem) {
        let factor = UnitConversion.weightFactor(from: userProfile.unitSystem, to: system)
        guard factor != 1 else { return }

        routines = routines.map { UnitConversion.converting($0, by: factor) }
        workoutHistory = workoutHistory.map { UnitConversion.converting($0, by: factor) }
        customExercises = customExercises.map { UnitConversion.converting($0, by: factor) }
        userProfile = UnitConversion.converting(userProfile, by: factor)
        userProfile.unitSystem = system
        if let session = activeDay {
            activeDay = UnitConversion.converting(session, by: factor)
            saveActiveWorkout()
        }

        saveRoutines()
        saveHistory()
        saveCustomExercises()
        saveProfile()
    }
    
    func updateGoalWeight(_ weight: Double?) {
        userProfile.goalWeight = weight
        saveProfile()
    }
    
    // MARK: - Persistence

    private func saveRoutines() {
        store.save(routines, to: StoreFile.routines)
    }

    private func saveHistory() {
        store.save(workoutHistory, to: StoreFile.history)
    }

    private func saveProfile() {
        store.save(userProfile, to: StoreFile.profile)
    }

    private func saveAppState() {
        store.save(appState, to: StoreFile.appState)
    }

    func saveActiveWorkout() {
        guard isWorkoutInProgress,
              let routineId = workoutRoutineId,
              let day = activeDay,
              let startTime = workoutStartTime else {
            return
        }
        let session = ActiveWorkoutSession(
            routineId: routineId,
            dayId: day.id,
            startTime: startTime,
            activeDay: day,
            routineName: activeWorkoutRoutineName
        )
        store.save(session, to: StoreFile.activeWorkout)
    }

    private func clearActiveWorkout() {
        store.remove(StoreFile.activeWorkout)
    }

    private func restoreActiveWorkout() {
        guard let session = store.load(ActiveWorkoutSession.self, from: StoreFile.activeWorkout) else {
            return
        }

        // The session holds everything needed to finish the workout, so it is kept
        // even if its routine was deleted (M1). Sessions saved by v1.2 have no
        // routine name; those still need their routine.
        let routine = routines.first(where: { $0.id == session.routineId })
        guard let routineName = routine?.name ?? session.routineName else {
            clearActiveWorkout()
            return
        }

        // Restore workout state
        isWorkoutInProgress = true
        workoutRoutineId = session.routineId
        activeWorkoutRoutineName = routineName
        activeDay = session.activeDay
        workoutStartTime = session.startTime
        elapsedTime = Date().timeIntervalSince(session.startTime)
        isViewingActiveWorkout = false // Don't auto-navigate, let user resume

        // Restart the timer
        workoutTimer?.invalidate()
        workoutTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self, let start = self.workoutStartTime else { return }
            self.elapsedTime = Date().timeIntervalSince(start)
        }
    }
    
    private func loadData() {
        // Load on the next main-queue turn rather than inside init, so views can
        // observe `isDataLoaded` flipping to true. Decoding happens on the main
        // actor: the data is small, and the models are main-actor isolated.
        DispatchQueue.main.async {
            // One-time move of v1.2 data out of UserDefaults (no-op afterward).
            LegacyUserDefaultsImporter(defaults: self.legacyDefaults, store: self.store).importIfNeeded()

            self.appState = self.store.load(AppState.self, from: StoreFile.appState) ?? AppState()
            let decodedRoutines = self.store.load([Routine].self, from: StoreFile.routines) ?? []
            let decodedHistory = self.store.load([CompletedWorkout].self, from: StoreFile.history) ?? []
            let decodedProfile = self.store.load(UserProfile.self, from: StoreFile.profile)

            self.routines = decodedRoutines

            // Bring the sample programs up to date. This replaces a series of
            // one-off checks (count, category, renamed exercises, weight format):
            // all of them meant "stored samples differ from the bundled ones".
            var remappedSampleIDs: [UUID: UUID] = [:]
            if self.storedSamplesNeedRefresh() {
                remappedSampleIDs = self.replaceSampleRoutinesWithBundled()
                self.appState.sampleProgramsVersion = Self.currentSampleVersion
                self.saveAppState()
                self.saveRoutines()
            }

            self.workoutHistory = decodedHistory
            if let profile = decodedProfile {
                self.userProfile = profile
            }
            let decodedCustom = self.store.load([Exercise].self, from: StoreFile.customExercises) ?? []
            self.customExercises = decodedCustom
            // Restore active routine selection
            if let uuid = self.appState.activeRoutineId {
                if let newID = remappedSampleIDs[uuid] {
                    // The active routine was a sample that was just replaced.
                    self.appState.activeRoutineId = newID
                    self.saveAppState()
                    self.activeRoutineId = newID
                } else {
                    self.activeRoutineId = uuid
                }
            }

            // Restore any in-progress workout
            self.restoreActiveWorkout()

            self.isDataLoaded = true
        }
    }

    // MARK: - Reordering
    func moveRoutine(from: Int, to: Int) {
        guard from != to, from >= 0, to >= 0, from < routines.count, to <= routines.count else { return }
        let item = routines.remove(at: from)
        let insertIndex = to > routines.count ? routines.count : to
        routines.insert(item, at: insertIndex)
        saveRoutines()
    }

    // MARK: - Tutorial Management
    func startTutorial() {
        userProfile.tutorialProgress.hasStartedTutorial = true
        userProfile.tutorialProgress.currentSection = .introduction
        userProfile.tutorialProgress.currentStepIndex = 0
        userProfile.tutorialProgress.hasSeenTutorialPrompt = true
        saveProfile()
    }

    func advanceTutorialStep() {
        guard let currentSection = userProfile.tutorialProgress.currentSection else { return }
        let steps = TutorialData.steps(for: currentSection)

        if userProfile.tutorialProgress.currentStepIndex < steps.count - 1 {
            // Move to next step in current section
            userProfile.tutorialProgress.currentStepIndex += 1
        } else {
            // Move to next section
            moveToNextTutorialSection()
        }
        saveProfile()
    }

    func goBackTutorialStep() {
        guard let currentSection = userProfile.tutorialProgress.currentSection else { return }

        if userProfile.tutorialProgress.currentStepIndex > 0 {
            // Go back one step in current section
            userProfile.tutorialProgress.currentStepIndex -= 1
        } else {
            // Go back to previous section
            moveToPreviousTutorialSection()
        }
        saveProfile()
    }

    private func moveToPreviousTutorialSection() {
        guard let current = userProfile.tutorialProgress.currentSection else { return }

        if let currentIndex = TutorialSection.allCases.firstIndex(of: current),
           currentIndex > 0 {
            let previousSection = TutorialSection.allCases[currentIndex - 1]
            userProfile.tutorialProgress.currentSection = previousSection
            let steps = TutorialData.steps(for: previousSection)
            userProfile.tutorialProgress.currentStepIndex = max(0, steps.count - 1)
        }
        // If already at first section, stay at first step
    }

    func skipTutorial() {
        userProfile.tutorialProgress.hasCompletedTutorial = true
        userProfile.tutorialProgress.hasSeenTutorialPrompt = true
        userProfile.tutorialProgress.currentSection = nil
        saveProfile()
    }

    func restartTutorial() {
        userProfile.tutorialProgress = TutorialProgress()
        userProfile.tutorialProgress.hasSeenTutorialPrompt = false
        saveProfile()
        shouldShowTutorialPrompt = true
    }

    private func moveToNextTutorialSection() {
        guard let current = userProfile.tutorialProgress.currentSection else { return }

        // Mark current section as completed
        userProfile.tutorialProgress.completedSections.insert(current.rawValue)

        // Find next section
        if let currentIndex = TutorialSection.allCases.firstIndex(of: current),
           currentIndex < TutorialSection.allCases.count - 1 {
            userProfile.tutorialProgress.currentSection = TutorialSection.allCases[currentIndex + 1]
            userProfile.tutorialProgress.currentStepIndex = 0
        } else {
            // Tutorial complete
            userProfile.tutorialProgress.hasCompletedTutorial = true
            userProfile.tutorialProgress.currentSection = nil
        }
    }

    var currentTutorialStep: TutorialStep? {
        guard let section = userProfile.tutorialProgress.currentSection else { return nil }
        let steps = TutorialData.steps(for: section)
        guard userProfile.tutorialProgress.currentStepIndex < steps.count else { return nil }
        return steps[userProfile.tutorialProgress.currentStepIndex]
    }

    var isTutorialActive: Bool {
        userProfile.tutorialProgress.hasStartedTutorial &&
        !userProfile.tutorialProgress.hasCompletedTutorial
    }
}
