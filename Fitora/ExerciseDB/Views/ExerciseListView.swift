import SwiftUI

struct ExerciseListView: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    @EnvironmentObject private var catalog: ExerciseCatalog
    @State private var searchText = ""
    @State private var selectedImageURLs: [URL]?
    @State private var showingCreateCustom = false
    
    var body: some View {
        NavigationView {
            Group {
                if catalog.isLoading {
                    ProgressView("Fetching Exercises...")
                } else if let error = catalog.errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.red)
                        Text(error)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await catalog.reload() }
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

                        if !fitoraViewModel.customExercises.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text("Custom Exercises")
                                        .font(.headline)
                                        .padding(.leading)
                                    Spacer()
                                }
                                ForEach(fitoraViewModel.customExercises) { exercise in
                                    CustomExerciseRow(fitoraViewModel: fitoraViewModel, exercise: exercise)
                                    Divider().padding(.leading, 80)
                                }
                            }
                        }
                        LazyVStack(spacing: 0) {
                            ForEach(ExerciseSearch.filter(catalog.exercises, by: searchText)) { exercise in
                                ExerciseRow(fitoraViewModel: fitoraViewModel, exercise: exercise) { urls in
                                    selectedImageURLs = urls
                                }
                                Divider().padding(.leading, 80)
                            }
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search exercises...")
                    .tutorialBeacon(isCurrentStep: fitoraViewModel.currentTutorialStep?.targetViewID == "exercise_search", showArrow: fitoraViewModel.currentTutorialStep?.showArrow ?? true, stepId: fitoraViewModel.currentTutorialStep?.id ?? "")
                }
            }
            .navigationTitle("Exercises")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingCreateCustom = true }) {
                        Label("Create Custom Exercise", systemImage: "plus.circle")
                            .tutorialBeacon(isCurrentStep: fitoraViewModel.currentTutorialStep?.targetViewID == "create_custom_exercise_button", showArrow: fitoraViewModel.currentTutorialStep?.showArrow ?? true, stepId: fitoraViewModel.currentTutorialStep?.id ?? "")
                    }
                }
            }
            .sheet(isPresented: $showingCreateCustom) {
                CreateCustomExerciseView(fitoraViewModel: fitoraViewModel, isPresented: $showingCreateCustom)
            }
            .task {
                await catalog.load()
            }
            .fullScreenCover(item: Binding(
                get: { selectedImageURLs.map { IdentifiableURLs(urls: $0) } },
                set: { if $0 == nil { selectedImageURLs = nil } }
            )) { item in
                FullScreenImageViewer(urls: item.urls)
            }
        }
    }
}

struct ExerciseRow: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    let exercise: ExerciseDB
    let onImageTap: ([URL]) -> Void

    var body: some View {
        NavigationLink(destination: ExerciseDetailView(fitoraViewModel: fitoraViewModel, exercise: exercise)) {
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
                        onImageTap(exercise.imageURLs)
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

struct IdentifiableURLs: Identifiable {
    let id = UUID()
    let urls: [URL]
}

struct CustomExerciseRow: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    let exercise: Exercise

    var body: some View {
        NavigationLink(destination: CustomExerciseDetailView(fitoraViewModel: fitoraViewModel, exercise: exercise)) {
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
                fitoraViewModel.deleteCustomExercise(exercise)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
