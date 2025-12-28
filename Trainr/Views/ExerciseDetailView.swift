import SwiftUI

struct ExerciseDetailView: View {
    @ObservedObject var viewModel: TrainrViewModel
    var routine: Routine
    var day: WorkoutDay
    @State var exercise: Exercise
    
    @State private var notes: String = ""
    
    var body: some View {
        VStack {
            TextField("Notes", text: $notes, onCommit: {
                var updatedExercise = exercise
                updatedExercise.notes = notes
                viewModel.updateExercise(updatedExercise, in: day, of: routine)
            })
            .textFieldStyle(RoundedBorderTextFieldStyle())
            .padding()
            
            List {
                ForEach(exercise.sets.indices, id: \.self) { index in
                    SetRowView(set: $exercise.sets[index], index: index + 1, weightUnit: viewModel.weightUnit, onUpdate: {
                        viewModel.updateExercise(exercise, in: day, of: routine)
                    }, calculate1RM: viewModel.calculate1RM)
                }
                .onDelete { indices in
                    exercise.sets.remove(atOffsets: indices)
                    viewModel.updateExercise(exercise, in: day, of: routine)
                }
                
                Button("Add Set") {
                    let newSet = WorkoutSet(reps: 0, weight: 0, type: .working)
                    exercise.sets.append(newSet)
                    viewModel.updateExercise(exercise, in: day, of: routine)
                }
            }
        }
        .navigationTitle(exercise.name)
        .onAppear {
            notes = exercise.notes
        }
    }
}

struct SetRowView: View {
    @Binding var set: WorkoutSet
    let index: Int
    let weightUnit: String
    var onUpdate: () -> Void
    var calculate1RM: (Double, Int) -> Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Set \(index)")
                    .fontWeight(.bold)
                Spacer()
                Picker("Type", selection: $set.type) {
                    ForEach(SetType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .onChange(of: set.type) { _ in onUpdate() }
            }
            
            HStack {
                TextField("Weight", value: $set.weight, formatter: NumberFormatter())
                    .keyboardType(.decimalPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 80)
                    .onChange(of: set.weight) { _ in onUpdate() }
                Text(weightUnit)
                
                Spacer()
                
                TextField("Reps", value: $set.reps, formatter: NumberFormatter())
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 60)
                    .onChange(of: set.reps) { _ in onUpdate() }
                Text("reps")
            }
            
            if set.type == .failure && set.reps > 0 {
                let oneRM = calculate1RM(set.weight, set.reps)
                Text("Est. 1RM: \(Int(oneRM)) \(weightUnit)")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding(.vertical, 5)
    }
}
