import SwiftUI

struct ExerciseListView: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    @StateObject private var viewModel = ExerciseViewModel()
    @State private var selectedImageURL: URL?
    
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
                }
            }
            .navigationTitle("Exercises")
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
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 60, height: 60)
                                .cornerRadius(8)
                                .onTapGesture {
                                    onImageTap(url)
                                }
                        } else if phase.error != nil {
                            Color.gray.opacity(0.2)
                                .frame(width: 60, height: 60)
                                .cornerRadius(8)
                                .overlay(Image(systemName: "photo").foregroundColor(.gray))
                        } else {
                            ProgressView()
                                .frame(width: 60, height: 60)
                        }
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
