import SwiftUI

struct LogView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @State private var selectedDate = Date()
    @State private var showingAddManual = false
    @State private var filteredWorkouts: [CompletedWorkout] = []
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Calendar Header with workout indicator
                VStack(spacing: 12) {
                    DatePicker("Select Date", selection: $selectedDate, displayedComponents: [.date])
                        .datePickerStyle(.graphical)
                        .tint(workoutsForDate(selectedDate).isEmpty ? .blue : .green)

                    // Workout indicator
                    if !workoutsForDate(selectedDate).isEmpty {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 8, height: 8)
                            Text("\(workoutsForDate(selectedDate).count) workout\(workoutsForDate(selectedDate).count == 1 ? "" : "s") logged")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(20)
                .padding()
                    
                    // Workouts for Selected Day
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Workouts on \(formatDate(selectedDate))")
                                .font(.headline)
                            Spacer()
                            Button(action: { showingAddManual = true }) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(.blue)
                            }
                        }
                        .padding(.horizontal)
                        
                        let workouts = filteredWorkouts
                    
                    if workouts.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.system(size: 40))
                                .foregroundColor(.secondary)
                            Text("No workouts logged for this day")
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 200)
                    } else {
                        List {
                            ForEach(workouts) { workout in
                                WorkoutLogRow(viewModel: viewModel, workout: workout)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            viewModel.deleteWorkout(workout)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                }
                
                Spacer()
            }
            .navigationTitle("Workout Log")
            .sheet(isPresented: $showingAddManual) {
                AddManualWorkoutView(viewModel: viewModel, date: selectedDate)
            }
            .onAppear {
                updateFilteredWorkouts()
            }
            .onChange(of: selectedDate) { _ in
                updateFilteredWorkouts()
            }
            .onChange(of: viewModel.workoutHistory) { _ in
                updateFilteredWorkouts()
            }
        }
    }
    
    private func updateFilteredWorkouts() {
        filteredWorkouts = viewModel.workoutHistory.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
    
    private func workoutsForDate(_ date: Date) -> [CompletedWorkout] {
        viewModel.workoutHistory.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
}

struct WorkoutLogRow: View {
    @ObservedObject var viewModel: TrainrViewModel
    var workout: CompletedWorkout
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.routineName)
                    .font(.headline)
                Text(workout.dayName ?? "Workout")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                if let duration = workout.duration {
                    Text(viewModel.formatTime(duration))
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                }
                Text("\(workout.exercises.count) exercises")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(formatTime(workout.date))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct AddManualWorkoutView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @Environment(\.dismiss) var dismiss
    var date: Date
    
    @State private var routineName = ""
    @State private var dayName = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Workout Details")) {
                    TextField("Routine Name", text: $routineName)
                        .focused($isFocused)
                    TextField("Day Name", text: $dayName)
                        .focused($isFocused)
                }
                
                Section {
                    Button("Add Workout") {
                        viewModel.addManualWorkout(date: date, routineName: routineName, dayName: dayName)
                        dismiss()
                    }
                    .disabled(routineName.isEmpty || dayName.isEmpty)
                }
            }
            .navigationTitle("Add Manual Workout")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isFocused = false
                    }
                }
            }
        }
    }
}
