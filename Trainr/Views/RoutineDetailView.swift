import SwiftUI

struct RoutineDetailView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @State var routine: Routine
    @State var day: WorkoutDay
    @State private var showingAddExercise = false
    @State private var showingCopyAlert = false
    @State private var renamingExercise: Exercise?
    @State private var newName = ""
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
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
                                .padding(.vertical, 12)
                                .padding(.horizontal, 24)
                                .background(LinearGradient(colors: [.blue, .blue.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .cornerRadius(100)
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
                    VStack(spacing: 16) {
                        ForEach(day.exercises.indices, id: \.self) { index in
                            ExerciseCard(
                                viewModel: viewModel,
                                routine: routine,
                                day: day,
                                exercise: $day.exercises[index],
                                onUpdate: {
                                    viewModel.updateExercise(day.exercises[index], in: day, of: routine)
                                },
                                onDelete: {
                                    viewModel.deleteExercise(at: IndexSet(integer: index), from: day, in: routine)
                                    refreshData()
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
                            Button(action: { showingAddExercise = true }) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add Exercise")
                                }
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(16)
                            }
                            
                            Button(action: {
                                viewModel.logWorkout(routine: routine, day: day)
                                presentationMode.wrappedValue.dismiss()
                            }) {
                                Text("Finish Workout")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(LinearGradient(colors: [.green, .green.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .foregroundColor(.white)
                                    .cornerRadius(16)
                                    .shadow(color: .green.opacity(0.2), radius: 10, x: 0, y: 5)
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
            AddExerciseView(viewModel: viewModel, routine: routine, day: day, isPresented: $showingAddExercise) {
                refreshData()
            }
        }
        .sheet(item: $renamingExercise) { exercise in
            RenameSheet(title: "Rename Exercise", name: $newName) {
                viewModel.renameExercise(exercise, in: day, of: routine, to: newName)
                refreshData()
            }
        }
        .onAppear {
            refreshData()
        }
    }
    
    func refreshData() {
        if let updatedRoutine = viewModel.routines.first(where: { $0.id == routine.id }) {
            self.routine = updatedRoutine
            if let updatedDay = updatedRoutine.days.first(where: { $0.id == day.id }) {
                self.day = updatedDay
            }
        }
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            Button(action: { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { exercise.isExpanded.toggle() } }) {
                HStack(spacing: 16) {
                    // Muscle Icon
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.1))
                            .frame(width: 44, height: 44)
                        Image(systemName: muscleIcon(for: exercise.target ?? exercise.category))
                            .foregroundColor(.blue)
                            .font(.system(size: 20, weight: .semibold))
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .font(.system(.headline, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Text(exercise.target ?? exercise.category)
                            .font(.caption.bold())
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
                                calculate1RM: viewModel.calculate1RM
                            )
                            if i < exercise.sets.count - 1 {
                                Divider().opacity(0.5)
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
    @State private var showingTypeInfo = false
    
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

