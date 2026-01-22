import SwiftUI

struct ExerciseListView: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    @StateObject private var viewModel = ExerciseViewModel()
    @State private var selectedImageURL: URL?
    @State private var showingCreateCustom = false
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    ProgressView("Fetching Exercises...")
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.red)
                        Text(error)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await viewModel.loadExercises() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    ScrollView {
                        // Aerobic exercises
                        VStack(alignment: .leading, spacing: 0) {
                            HStack {
                                Text("Aerobic")
                                    .font(.headline)
                                    .padding(.leading)
                                Spacer()
                            }
                            NavigationLink(destination: CardioDetailView()) {
                                HStack(spacing: 16) {
                                    Color.green.opacity(0.15)
                                        .frame(width: 60, height: 60)
                                        .cornerRadius(8)
                                        .overlay(Image(systemName: "heart.fill").foregroundColor(.red))

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Cardio")
                                            .font(.headline)
                                            .foregroundColor(.primary)
                                            .lineLimit(1)

                                        Text("Time")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Image(systemName: "chevron.right")
                                        .font(.caption.bold())
                                        .foregroundColor(.secondary.opacity(0.5))
                                }
                                .padding()
                            }

                            // Custom exercises header will follow
                        }

                        if !trainrViewModel.customExercises.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text("Custom Exercises")
                                        .font(.headline)
                                        .padding(.leading)
                                    Spacer()
                                }
                                ForEach(trainrViewModel.customExercises) { exercise in
                                    CustomExerciseRow(trainrViewModel: trainrViewModel, exercise: exercise)
                                    Divider().padding(.leading, 80)
                                }
                            }
                        }
                        LazyVStack(spacing: 0) {
                            ForEach(viewModel.filteredExercises) { exercise in
                                ExerciseRow(trainrViewModel: trainrViewModel, exercise: exercise) { url in
                                    selectedImageURL = url
                                }
                                Divider().padding(.leading, 80)
                            }
                        }
                    }
                    .searchable(text: $viewModel.searchText, prompt: "Search exercises...")
                    .tutorialBeacon(isCurrentStep: trainrViewModel.currentTutorialStep?.targetViewID == "exercise_search", showArrow: trainrViewModel.currentTutorialStep?.showArrow ?? true, stepId: trainrViewModel.currentTutorialStep?.id ?? "")
                }
            }
            .navigationTitle("Exercises")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingCreateCustom = true }) {
                        Label("Create Custom Exercise", systemImage: "plus.circle")
                            .tutorialBeacon(isCurrentStep: trainrViewModel.currentTutorialStep?.targetViewID == "create_custom_exercise_button", showArrow: trainrViewModel.currentTutorialStep?.showArrow ?? true, stepId: trainrViewModel.currentTutorialStep?.id ?? "")
                    }
                }
            }
            .sheet(isPresented: $showingCreateCustom) {
                CreateCustomExerciseView(trainrViewModel: trainrViewModel, isPresented: $showingCreateCustom)
            }
            .task {
                await viewModel.loadExercises()
            }
            .fullScreenCover(item: Binding(
                get: { selectedImageURL.map { IdentifiableURL(url: $0) } },
                set: { if $0 == nil { selectedImageURL = nil } }
            )) { item in
                FullScreenImageViewer(url: item.url)
            }
        }
    }
}

struct ExerciseRow: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    let exercise: ExerciseDB
    let onImageTap: (URL) -> Void
    
    var body: some View {
        NavigationLink(destination: ExerciseDetailView(trainrViewModel: trainrViewModel, exercise: exercise)) {
            HStack(spacing: 16) {
                // Thumbnail
                if let url = exercise.thumbnailURL {
                    CachedAsyncImage(url: url) {
                        Color.gray.opacity(0.2)
                            .overlay(ProgressView())
                    }
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 60, height: 60)
                    .cornerRadius(8)
                    .onTapGesture {
                        onImageTap(url)
                    }
                } else {
                    Color.gray.opacity(0.2)
                        .frame(width: 60, height: 60)
                        .cornerRadius(8)
                        .overlay(Image(systemName: "photo").foregroundColor(.gray))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(exercise.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Text(exercise.primaryMuscles.joined(separator: ", ").capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(.secondary.opacity(0.5))
            }
            .padding()
        }
    }
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct CustomExerciseRow: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    let exercise: Exercise

    var body: some View {
        NavigationLink(destination: CustomExerciseDetailView(trainrViewModel: trainrViewModel, exercise: exercise)) {
            HStack(spacing: 16) {
                Color.gray.opacity(0.15)
                    .frame(width: 60, height: 60)
                    .cornerRadius(8)
                    .overlay(Image(systemName: "star.fill").foregroundColor(.yellow))

                VStack(alignment: .leading, spacing: 4) {
                    Text(exercise.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    Text(exercise.target ?? exercise.category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(.secondary.opacity(0.5))
            }
            .padding()
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                trainrViewModel.deleteCustomExercise(exercise)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
