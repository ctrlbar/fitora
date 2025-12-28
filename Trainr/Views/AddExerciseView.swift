import SwiftUI

struct AddExerciseView: View {
    @ObservedObject var viewModel: TrainrViewModel
    var routine: Routine
    var day: WorkoutDay
    @Binding var isPresented: Bool
    var onAdd: () -> Void
    
    @State private var searchText = ""
    
    let exercises = ExerciseData.allExercises
    
    var filteredExercises: [String] {
        if searchText.isEmpty {
            return exercises
        } else {
            return exercises.filter { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationView {
            List(filteredExercises, id: \.self) { exerciseName in
                Button(action: {
                    viewModel.addExercise(to: day, in: routine, exerciseName: exerciseName)
                    onAdd()
                    isPresented = false
                }) {
                    HStack {
                        Text(exerciseName)
                        Spacer()
                        Text(ExerciseData.targetFor(exerciseName))
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle("Add Exercise")
            .toolbar {
                Button("Cancel") { isPresented = false }
            }
        }
    }
}
