import SwiftUI

struct AddExerciseView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @StateObject private var exerciseViewModel = ExerciseViewModel()
    @State private var showingCreateCustom = false
    let routineID: UUID
    let dayID: UUID
    @Binding var isPresented: Bool
    var onAdd: () -> Void
    
    private var routine: Routine? {
        viewModel.routines.first(where: { $0.id == routineID })
    }
    
    private var day: WorkoutDay? {
        routine?.days.first(where: { $0.id == dayID })
    }
    
    var body: some View {
        NavigationView {
            Group {
                if exerciseViewModel.isLoading {
                    ProgressView("Loading exercises...")
                } else {
                    List {
                        HStack {
                            Spacer()
                            Button(action: { showingCreateCustom = true }) {
                                HStack {
                                    Image(systemName: "plus.circle")
                                    Text("Create Custom Exercise")
                                }
                            }
                            Spacer()
                        }
                        // Built-ins
                        Section(header: Text("Built-ins")) {
                            Button(action: {
                                if let day = day, let routine = routine {
                                    let newExercise = Exercise(name: "Cardio", category: "Cardio", target: nil, isExpanded: true, imagePaths: [], isTimeBased: true)
                                    viewModel.addExercise(to: day, in: routine, exercise: newExercise)
                                    onAdd()
                                    isPresented = false
                                }
                            }) {
                                HStack {
                                    Color.green.opacity(0.2)
                                        .frame(width: 40, height: 40)
                                        .cornerRadius(5)
                                    VStack(alignment: .leading) {
                                        Text("Cardio")
                                            .font(.headline)
                                        Text("Time")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                }
                            }
                        }
                        if !viewModel.customExercises.isEmpty {
                            Section(header: Text("Custom Exercises")) {
                                ForEach(viewModel.customExercises) { custom in
                                    Button(action: {
                                        if let day = day, let routine = routine {
                                            let newExercise = Exercise(
                                                name: custom.name,
                                                category: custom.category,
                                                target: custom.target,
                                                notes: custom.notes,
                                                sets: custom.sets,
                                                isExpanded: true,
                                                imagePaths: custom.imagePaths
                                            )
                                            viewModel.addExercise(to: day, in: routine, exercise: newExercise)
                                            onAdd()
                                            isPresented = false
                                        }
                                    }) {
                                        HStack {
                                            Color.gray.opacity(0.2)
                                                .frame(width: 40, height: 40)
                                                .cornerRadius(5)

                                            VStack(alignment: .leading) {
                                                Text(custom.name)
                                                    .font(.headline)
                                                Text(custom.target ?? custom.category)
                                                    .font(.caption)
                                                    .foregroundColor(.gray)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Section(header: Text("Exercise DB")) {
                            ForEach(exerciseViewModel.filteredExercises) { exercise in
                                Button(action: {
                                    if let day = day, let routine = routine {
                                        let newExercise = Exercise(
                                            name: exercise.name,
                                            category: exercise.category,
                                            target: exercise.primaryMuscles.first,
                                            isExpanded: true,
                                            imagePaths: exercise.images
                                        )
                                        viewModel.addExercise(to: day, in: routine, exercise: newExercise)
                                        onAdd()
                                        isPresented = false
                                    }
                                }) {
                                    HStack {
                                        if let url = exercise.thumbnailURL {
                                            AsyncImage(url: url) { image in
                                                image.resizable().aspectRatio(contentMode: .fill)
                                            } placeholder: {
                                                Color.gray.opacity(0.2)
                                            }
                                            .frame(width: 40, height: 40)
                                            .cornerRadius(5)
                                        }

                                        VStack(alignment: .leading) {
                                            Text(exercise.name)
                                                .font(.headline)
                                            Text(exercise.primaryMuscles.joined(separator: ", "))
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .sheet(isPresented: $showingCreateCustom) {
                        CreateCustomExerciseView(trainrViewModel: viewModel, isPresented: $showingCreateCustom)
                    }
                }
            }
            .searchable(text: $exerciseViewModel.searchText, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle("Add Exercise")
            .toolbar {
                Button("Cancel") { isPresented = false }
            }
            .task {
                await exerciseViewModel.loadExercises()
            }
        }
    }
}
