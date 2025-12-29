import Foundation

enum ExerciseServiceError: Error {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case noData
}

class ExerciseService {
    private let exercisesURL = URL(string: "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json")!
    
    func fetchExercises() async throws -> [ExerciseDB] {
        let (data, response) = try await URLSession.shared.data(from: exercisesURL)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ExerciseServiceError.noData
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([ExerciseDB].self, from: data)
        } catch {
            throw ExerciseServiceError.decodingError(error)
        }
    }
}
