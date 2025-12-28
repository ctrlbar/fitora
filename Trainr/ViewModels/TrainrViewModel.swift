import SwiftUI
import Combine

class TrainrViewModel: ObservableObject {
    @Published var routines: [Routine] = []
    @Published var workoutHistory: [CompletedWorkout] = []
    @Published var userProfile: UserProfile = UserProfile(height: 175, age: 25, currentWeight: 70, currentBodyFat: 15)
    
    private let routinesKey = "saved_routines"
    private let historyKey = "workout_history"
    private let profileKey = "user_profile"
    
    var weightUnit: String {
        userProfile.unitSystem == .imperial ? "lbs" : "kg"
    }
    
    var heightUnit: String {
        userProfile.unitSystem == .imperial ? "in" : "cm"
    }
    
    init() {
        loadData()
        if routines.isEmpty {
            routines = ExerciseData.sampleRoutines
        }
        clearSampleNotes() // Clean up old notes from typable boxes
    }
    
    private func clearSampleNotes() {
        let notesToClear = [
            "Lighter weight to prepare muscles",
            "Standard set for building muscle/strength",
            "Push until you cannot complete another rep"
        ]
        
        for rIndex in routines.indices {
            for dIndex in routines[rIndex].days.indices {
                for eIndex in routines[rIndex].days[dIndex].exercises.indices {
                    for sIndex in routines[rIndex].days[dIndex].exercises[eIndex].sets.indices {
                        if notesToClear.contains(routines[rIndex].days[dIndex].exercises[eIndex].sets[sIndex].notes) {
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
    func addExercise(to day: WorkoutDay, in routine: Routine, exerciseName: String) {
        if let routineIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dayIndex = routines[routineIndex].days.firstIndex(where: { $0.id == day.id }) {
            let target = ExerciseData.targetFor(exerciseName)
            // V5: isExpanded defaults to true ONLY on creation
            let newExercise = Exercise(name: exerciseName, category: "General", target: target, isExpanded: true)
            routines[routineIndex].days[dayIndex].exercises.append(newExercise)
            saveRoutines()
        }
    }
    
    func updateExercise(_ exercise: Exercise, in day: WorkoutDay, of routine: Routine) {
        if let routineIndex = routines.firstIndex(where: { $0.id == routine.id }),
           let dayIndex = routines[routineIndex].days.firstIndex(where: { $0.id == day.id }),
           let exerciseIndex = routines[routineIndex].days[dayIndex].exercises.firstIndex(where: { $0.id == exercise.id }) {
            routines[routineIndex].days[dayIndex].exercises[exerciseIndex] = exercise
            saveRoutines()
        }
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
    func logWorkout(routine: Routine, day: WorkoutDay) {
        let completed = CompletedWorkout(date: Date(), routineName: routine.name, dayName: day.name, exercises: day.exercises)
        workoutHistory.append(completed)
        saveHistory()
    }
    
    func getExerciseHistory(name: String) -> [(Date, Double)] {
        var history: [(Date, Double)] = []
        for workout in workoutHistory {
            if let exercise = workout.exercises.first(where: { $0.name == name }) {
                let maxWeight = exercise.sets.map { $0.weight }.max() ?? 0
                if maxWeight > 0 {
                    history.append((workout.date, maxWeight))
                }
            }
        }
        return history.sorted { $0.0 < $1.0 }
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
        if let index = workoutHistory.firstIndex(where: { $0.date == oldDate }) {
            workoutHistory[index].date = newDate
            if let exerciseIndex = workoutHistory[index].exercises.firstIndex(where: { $0.name == exerciseName }) {
                // Update all sets to the new weight to ensure max weight is updated
                for setIndex in workoutHistory[index].exercises[exerciseIndex].sets.indices {
                    workoutHistory[index].exercises[exerciseIndex].sets[setIndex].weight = newWeight
                }
            }
            saveHistory()
        }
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
    
    // MARK: - Persistence
    private func saveRoutines() {
        if let encoded = try? JSONEncoder().encode(routines) {
            UserDefaults.standard.set(encoded, forKey: routinesKey)
        }
    }
    
    private func saveHistory() {
        if let encoded = try? JSONEncoder().encode(workoutHistory) {
            UserDefaults.standard.set(encoded, forKey: historyKey)
        }
    }
    
    private func saveProfile() {
        if let encoded = try? JSONEncoder().encode(userProfile) {
            UserDefaults.standard.set(encoded, forKey: profileKey)
        }
    }
    
    private func loadData() {
        if let data = UserDefaults.standard.data(forKey: routinesKey),
           let decoded = try? JSONDecoder().decode([Routine].self, from: data) {
            routines = decoded
        }
        
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let decoded = try? JSONDecoder().decode([CompletedWorkout].self, from: data) {
            workoutHistory = decoded
        }
        
        if let data = UserDefaults.standard.data(forKey: profileKey),
           let decoded = try? JSONDecoder().decode(UserProfile.self, from: data) {
            userProfile = decoded
        }
    }
}
