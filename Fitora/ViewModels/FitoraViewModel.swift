import SwiftUI
import Combine
import UserNotifications
import os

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

    /// Where all app data is stored. The app uses `.standard`; tests pass a
    /// throwaway suite so they never touch real data or each other.
    private let defaults: UserDefaults

    private let routinesKey = "saved_routines"
    private let historyKey = "workout_history"
    private let profileKey = "user_profile"
    private let customExercisesKey = "custom_exercises"
    private let activeRoutineKey = "active_routine_id"
    private let activeWorkoutSessionKey = "active_workout_session"
    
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

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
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
        let customRoutines = routines.filter { $0.isCustom }
        routines = ExerciseData.sampleRoutines + customRoutines
        saveRoutines()
        clearSampleNotes()
    }

    // MARK: - Active Routine
    func setActiveRoutine(_ routine: Routine?) {
        activeRoutineId = routine?.id
        if let id = routine?.id {
            self.defaults.set(id.uuidString, forKey: activeRoutineKey)
        } else {
            self.defaults.removeObject(forKey: activeRoutineKey)
        }
    }
    
    private func clearSampleNotes() {
        for rIndex in routines.indices {
            // Only clear notes from sample (non-custom) routines
            if !routines[rIndex].isCustom {
                for dIndex in routines[rIndex].days.indices {
                    for eIndex in routines[rIndex].days[dIndex].exercises.indices {
                        for sIndex in routines[rIndex].days[dIndex].exercises[eIndex].sets.indices {
                            routines[rIndex].days[dIndex].exercises[eIndex].sets[sIndex].notes = ""
                        }
                    }
                }
            }
        }
        saveRoutines()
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
        persist(customExercises, forKey: customExercisesKey)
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
    func addExercise(to day: WorkoutDay, in routine: Routine, exercise: Exercise) {
        if let routineIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dayIndex = routines[routineIndex].days.firstIndex(where: { $0.id == day.id }) {
            routines[routineIndex].days[dayIndex].exercises.append(exercise)
            saveRoutines()
        }
    }
    
    func updateExercise(_ exercise: Exercise, in day: WorkoutDay, of routine: Routine) {
        if let routineIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dayIndex = routines[routineIndex].days.firstIndex(where: { $0.id == day.id }),
           let exerciseIndex = routines[routineIndex].days[dayIndex].exercises.firstIndex(where: { $0.id == exercise.id }) {
            routines[routineIndex].days[dayIndex].exercises[exerciseIndex] = exercise
            saveRoutines()

            // Only sync to history during active workout
            // finishWorkout() will handle logging when workout completes
            if isWorkoutInProgress {
                syncExerciseToHistory(exercise, routineName: routine.name, dayName: day.name)
            }
        }
    }
    
    private func syncExerciseToHistory(_ exercise: Exercise, routineName: String, dayName: String) {
        // Don't create history logs during an active workout - finishWorkout() will handle it
        if isWorkoutInProgress {
            return
        }
        
        let calendar = Calendar.current
        let today = Date()
        
        // Find a workout from today with the same routine and day name
        if let index = workoutHistory.firstIndex(where: { 
            calendar.isDate($0.date, inSameDayAs: today) && 
            $0.routineName == routineName && 
            $0.dayName == dayName 
        }) {
            // If this workout already has a duration, it was created by finishWorkout() - don't modify it
            if workoutHistory[index].duration != nil {
                return
            }
            
            // Update or add the exercise
            if let exIndex = workoutHistory[index].exercises.firstIndex(where: { $0.name == exercise.name }) {
                workoutHistory[index].exercises[exIndex] = exercise
            } else {
                workoutHistory[index].exercises.append(exercise)
            }
        } else {
            // Create new entry for today
            let newWorkout = CompletedWorkout(date: today, routineName: routineName, dayName: dayName, exercises: [exercise])
            workoutHistory.append(newWorkout)
        }
        saveHistory()
    }
    
    func deleteExercise(at offsets: IndexSet, from day: WorkoutDay, in routine: Routine) {
        if let routineIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dayIndex = routines[routineIndex].days.firstIndex(where: { $0.id == day.id }) {
            routines[routineIndex].days[dayIndex].exercises.remove(atOffsets: offsets)
            saveRoutines()
        }
    }
    
    func renameExercise(_ exercise: Exercise, in day: WorkoutDay, of routine: Routine, to newName: String) {
        if let rIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dIndex = routines[rIndex].days.firstIndex(where: { $0.id == day.id }),
           let eIndex = routines[rIndex].days[dIndex].exercises.firstIndex(where: { $0.id == exercise.id }) {
            routines[rIndex].days[dIndex].exercises[eIndex].name = newName
            saveRoutines()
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
        activeRoutineId = routine.id
        lastPRRecords = [] // PRs belong to the previous workout's summary

        // Create a fresh copy of the day with all exercises unchecked
        var freshDay = day
        for i in 0..<freshDay.exercises.count {
            freshDay.exercises[i].isCompleted = false
        }
        activeDay = freshDay

        // finishWorkout() reads completion from the routine's day (C1), so clear its
        // checkmarks too: a stale check left by a lost session must not be logged.
        if let rIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dIndex = routines[rIndex].days.firstIndex(where: { $0.id == day.id }) {
            for eIndex in routines[rIndex].days[dIndex].exercises.indices {
                routines[rIndex].days[dIndex].exercises[eIndex].isCompleted = false
            }
            saveRoutines()
        }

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
        guard let activeDay = activeDay else { return }
        if let index = activeDay.exercises.firstIndex(where: { $0.id == exerciseId }) {
            self.activeDay?.exercises[index].isCompleted.toggle()
            saveActiveWorkout()
        }
    }
    
    func finishWorkout() {
        guard let routine = activeRoutine, let session = activeDay else {
            resetWorkoutState()
            return
        }

        // The workout screen edits the routine's day, so that is where the values
        // entered during this workout (and any exercises added mid-workout) live.
        // `activeDay` is only a snapshot from when the workout started (issue C1).
        // Stage 2 replaces this with a dedicated workout-session model.
        let day = routine.days.first(where: { $0.id == session.id }) ?? session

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
            routineName: routine.name,
            dayName: day.name,
            duration: elapsedTime,
            exercises: completedExercises
        )
        
        // If there is an existing (earlier) entry for the same routine/day today without a duration,
        // replace it with the completed workout to avoid duplicate entries created by sync paths.
        let calendar = Calendar.current
        if let idx = workoutHistory.firstIndex(where: {
            calendar.isDate($0.date, inSameDayAs: Date()) &&
            $0.routineName == routine.name &&
            $0.dayName == day.name &&
            $0.duration == nil
        }) {
            workoutHistory[idx] = completed
        } else if let last = workoutHistory.last,
                  last.routineName == routine.name,
                  last.dayName == day.name,
                  Date().timeIntervalSince(last.date) < 10 {
            // As a fallback, if the last item is a near-duplicate, replace it
            workoutHistory[workoutHistory.count - 1] = completed
        } else {
            workoutHistory.append(completed)
        }
        saveHistory()
        
        lastCompletedWorkout = completed
        showWorkoutSummary = true

        // v30: clear all checklist state so next workout starts with no checked items
        resetAllChecklists()

        resetWorkoutState()
    }

    /// v30: Clear all `isCompleted` flags on exercises and sets across all routines
    func resetAllChecklists() {
        for rIndex in routines.indices {
            for dIndex in routines[rIndex].days.indices {
                for eIndex in routines[rIndex].days[dIndex].exercises.indices {
                    // clear exercise-level completion
                    routines[rIndex].days[dIndex].exercises[eIndex].isCompleted = false
                    // clear per-set completion flags
                    for sIndex in routines[rIndex].days[dIndex].exercises[eIndex].sets.indices {
                        routines[rIndex].days[dIndex].exercises[eIndex].sets[sIndex].isCompleted = false
                    }
                }
            }
        }
        saveRoutines()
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
        // lastPRRecords is deliberately NOT cleared here: finishWorkout() calls this
        // right after detecting PRs, and the summary sheet reads them afterward (H1).
        // They are cleared when the next workout starts.
        clearActiveWorkout()
    }
    
    func logWorkout(routine: Routine, day: WorkoutDay) {
        let completed = CompletedWorkout(date: Date(), routineName: routine.name, dayName: day.name, exercises: day.exercises)
        workoutHistory.append(completed)
        saveHistory()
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
    
    func setUnitSystem(_ system: UnitSystem) {
        userProfile.unitSystem = system
        saveProfile()
    }
    
    func updateGoalWeight(_ weight: Double?) {
        userProfile.goalWeight = weight
        saveProfile()
    }
    
    // MARK: - Persistence

    private static let logger = Logger(subsystem: "Fitora", category: "Persistence")

    /// Encodes `value` and stores it under `key`, synchronously, on the main actor.
    ///
    /// Saves used to be dispatched to a concurrent background queue, so two quick
    /// saves could finish in either order and an older snapshot could win, and a
    /// save could still be pending when the app was killed (C3). The data is small,
    /// so encoding on the main actor is cheap. Once `set` returns, UserDefaults
    /// owns the value and persists it even if the app is killed right afterward.
    private func persist<T: Encodable>(_ value: T, forKey key: String) {
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            Self.logger.error("Failed to encode \(key, privacy: .public): \(String(describing: error), privacy: .public)")
        }
    }

    /// Decodes the value stored under `key`, or returns nil if nothing is stored.
    ///
    /// If data exists but can't be decoded (for example after an incompatible
    /// model change), the raw bytes are copied to `<key>.unreadable-backup` before
    /// returning nil. Callers then start from empty data, and their next save
    /// replaces the original, but the backup keeps a recoverable copy (C2).
    private func loadStored<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            Self.logger.error("Stored \(key, privacy: .public) could not be decoded; backing it up. \(String(describing: error), privacy: .public)")
            let backupKey = key + ".unreadable-backup"
            // Keep the first unreadable copy; a later failure must not replace it.
            if defaults.data(forKey: backupKey) == nil {
                defaults.set(data, forKey: backupKey)
            }
            return nil
        }
    }

    private func saveRoutines() {
        persist(routines, forKey: routinesKey)
    }

    private func saveHistory() {
        persist(workoutHistory, forKey: historyKey)
    }

    private func saveProfile() {
        persist(userProfile, forKey: profileKey)
    }

    func saveActiveWorkout() {
        guard isWorkoutInProgress,
              let routine = activeRoutine,
              let day = activeDay,
              let startTime = workoutStartTime else {
            return
        }
        let session = ActiveWorkoutSession(
            routineId: routine.id,
            dayId: day.id,
            startTime: startTime,
            activeDay: day
        )
        persist(session, forKey: activeWorkoutSessionKey)
    }

    private func clearActiveWorkout() {
        self.defaults.removeObject(forKey: activeWorkoutSessionKey)
    }

    private func restoreActiveWorkout() {
        guard let session = loadStored(ActiveWorkoutSession.self, forKey: activeWorkoutSessionKey) else {
            return
        }

        // Find the routine
        guard let routine = routines.first(where: { $0.id == session.routineId }) else {
            clearActiveWorkout()
            return
        }

        // Restore workout state
        isWorkoutInProgress = true
        activeRoutineId = routine.id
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
            let decodedRoutines = self.loadStored([Routine].self, forKey: self.routinesKey) ?? []
            let decodedHistory = self.loadStored([CompletedWorkout].self, forKey: self.historyKey) ?? []
            let decodedProfile = self.loadStored(UserProfile.self, forKey: self.profileKey)

            self.routines = decodedRoutines

            // Ensure sample routine notes are cleared on load (fixes old device data)
            self.clearSampleNotes()

            // If no sample routines exist, restore them
            if !self.routines.contains(where: { !$0.isCustom }) {
                let samples = ExerciseData.sampleRoutines
                self.routines.insert(contentsOf: samples, at: 0)
                self.saveRoutines()
                self.clearSampleNotes()
            } else {
                // Check if existing sample routines need migration
                var needsMigration = false

                // v71: Added Bodyweight workout category
                let lastSampleVersion = self.defaults.integer(forKey: "sampleProgramsVersion")
                let currentSampleVersion = 71 // Increment this when sample programs change
                if lastSampleVersion < currentSampleVersion {
                    needsMigration = true
                    self.defaults.set(currentSampleVersion, forKey: "sampleProgramsVersion")
                }

                // Check if number of sample programs has changed (new programs added)
                if !needsMigration {
                    let currentSampleCount = self.routines.filter { !$0.isCustom }.count
                    let expectedSampleCount = ExerciseData.sampleRoutines.count
                    if currentSampleCount != expectedSampleCount {
                        needsMigration = true
                    }
                }

                // Check for missing categories (v64 migration)
                if !needsMigration {
                    for routine in self.routines where !routine.isCustom {
                        if routine.category == nil {
                            needsMigration = true
                            break
                        }
                    }
                }

                // Check for old exercise names (v65 migration - dumbbell exercises renamed)
                if !needsMigration {
                    for routine in self.routines where !routine.isCustom {
                        for day in routine.days {
                            for exercise in day.exercises {
                                // Check for old exercise names or incorrect image paths
                                if exercise.name == "Dumbbell Shoulder Press" ||
                                   exercise.name == "Dumbbell Pullover" ||
                                   exercise.name == "Bent Over Dumbbell Row" ||
                                   exercise.name == "Dumbbell Tricep Extension" ||
                                   (exercise.name == "Dumbbell Tricep Extension - Pronated Grip" &&
                                    exercise.imagePaths.contains("Dumbbell_Tricep_Extension-Pronated_Grip/0.jpg")) {
                                    needsMigration = true
                                    break
                                }
                            }
                            if needsMigration { break }
                        }
                        if needsMigration { break }
                    }
                }

                // Check for old weight format (weight: 0 -> weight: nil)
                if !needsMigration {
                    for routine in self.routines where !routine.isCustom {
                        for day in routine.days {
                            for exercise in day.exercises {
                                for set in exercise.sets {
                                    if let weight = set.weight, weight == 0 {
                                        needsMigration = true
                                        break
                                    }
                                }
                                if needsMigration { break }
                            }
                            if needsMigration { break }
                        }
                        if needsMigration { break }
                    }
                }

                // Auto-refresh sample programs if they need migration
                if needsMigration {
                    let customRoutines = self.routines.filter { $0.isCustom }
                    self.routines = ExerciseData.sampleRoutines + customRoutines
                    self.saveRoutines()
                    self.clearSampleNotes()
                }
            }

            self.workoutHistory = decodedHistory
            if let profile = decodedProfile {
                self.userProfile = profile
            }
            let decodedCustom = self.loadStored([Exercise].self, forKey: self.customExercisesKey) ?? []
            self.customExercises = decodedCustom
            // Restore active routine selection
            if let activeID = self.defaults.string(forKey: self.activeRoutineKey), let uuid = UUID(uuidString: activeID) {
                self.activeRoutineId = uuid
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

    func moveExercise(in routine: Routine, day: WorkoutDay, from: Int, to: Int) {
        guard let rIndex = routines.firstIndex(where: { $0.id == routine.id }),
              let dIndex = routines[rIndex].days.firstIndex(where: { $0.id == day.id }) else { return }
        var exercises = routines[rIndex].days[dIndex].exercises
        guard from != to, from >= 0, to >= 0, from < exercises.count, to <= exercises.count else { return }
        let item = exercises.remove(at: from)
        let insertIndex = to > exercises.count ? exercises.count : to
        exercises.insert(item, at: insertIndex)
        routines[rIndex].days[dIndex].exercises = exercises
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
