import Foundation
import Combine

@MainActor
class ExerciseViewModel: ObservableObject {
    @Published var exercises: [ExerciseDB] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchText = ""
    
    private let service = ExerciseService()
    
    var filteredExercises: [ExerciseDB] {
        if searchText.isEmpty {
            return exercises
        } else {
            return exercises.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    func loadExercises() async {
        guard exercises.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            exercises = try await service.fetchExercises()
        } catch {
            errorMessage = "Failed to load exercises: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}
