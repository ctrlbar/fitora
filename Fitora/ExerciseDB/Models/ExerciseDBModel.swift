import Foundation

struct ExerciseDB: Identifiable, Codable, Sendable {
    let id: String
    let name: String
    let force: String?
    let level: String
    let mechanic: String?
    let equipment: String?
    let primaryMuscles: [String]
    let secondaryMuscles: [String]
    let instructions: [String]
    let category: String
    let images: [String]
    
    // Computed property for the first image thumbnail
    var thumbnailURL: URL? {
        guard let firstImage = images.first else { return nil }
        return URL(string: "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/\(firstImage)")
    }
    
    // Computed property for all image URLs
    var imageURLs: [URL] {
        images.compactMap { URL(string: "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/\($0)") }
    }
}
