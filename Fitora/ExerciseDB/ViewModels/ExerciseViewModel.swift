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
            let normalizedSearch = normalizeForSearch(searchText)
            let searchWords = searchText.lowercased().split(separator: " ").map(String.init)

            return exercises.filter { exercise in
                // Check exact match first
                if exercise.name.localizedCaseInsensitiveContains(searchText) {
                    return true
                }

                // Check normalized match (handles "Push Ups" vs "Pushups" vs "Push-Ups")
                let normalizedName = normalizeForSearch(exercise.name)
                if normalizedName.contains(normalizedSearch) {
                    return true
                }

                // Check if all search words are found in the name (word order independent)
                let nameLower = exercise.name.lowercased()
                if searchWords.allSatisfy({ word in
                    nameLower.contains(word) || normalizedName.contains(normalizeForSearch(word))
                }) {
                    return true
                }

                // Check muscle groups
                let muscleMatch = exercise.primaryMuscles.contains { muscle in
                    muscle.localizedCaseInsensitiveContains(searchText) ||
                    normalizeForSearch(muscle).contains(normalizedSearch)
                }
                if muscleMatch {
                    return true
                }

                return false
            }
        }
    }

    /// Normalizes a string for fuzzy search by removing spaces, hyphens, underscores and converting to lowercase
    private func normalizeForSearch(_ text: String) -> String {
        var normalized = text
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "'", with: "")

        // Handle common singular/plural variations
        if normalized.hasSuffix("s") {
            // Keep both forms for matching
        }

        return normalized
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
