import Foundation
import os

enum ExerciseServiceError: Error {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case noData
}

// Model for GitHub tree API response
nonisolated private struct GitHubTree: Decodable {
    let tree: [TreeNode]

    struct TreeNode: Decodable {
        let path: String
        let type: String
    }
}

// Model for wrkout exercise format (slightly different from ExerciseDB)
nonisolated private struct WrkoutExercise: Decodable {
    let name: String
    let force: String?
    let level: String
    let mechanic: String?
    let equipment: String?
    let primaryMuscles: [String]
    let secondaryMuscles: [String]
    let instructions: [String]
    let category: String

    func toExerciseDB(folderName: String) -> ExerciseDB {
        // wrkout doesn't include images array in exercise.json, construct from folder name
        let images = ["\(folderName)/0.jpg", "\(folderName)/1.jpg"]
        return ExerciseDB(
            id: folderName,
            name: name,
            force: force,
            level: level,
            mechanic: mechanic,
            equipment: equipment,
            primaryMuscles: primaryMuscles,
            secondaryMuscles: secondaryMuscles,
            instructions: instructions,
            category: category,
            images: images
        )
    }
}

nonisolated final class ExerciseService: Sendable {
    private static let logger = Logger(subsystem: "Fitora", category: "ExerciseService")

    // Primary source - has consolidated JSON
    private let yuhanasURL = URL(string: "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json")!

    // Secondary source - requires fetching tree then individual exercises
    private let wrkoutTreeURL = URL(string: "https://api.github.com/repos/wrkout/exercises.json/git/trees/master?recursive=1")!
    private let wrkoutExerciseBaseURL = "https://raw.githubusercontent.com/wrkout/exercises.json/master/exercises"

    func fetchExercises() async throws -> [ExerciseDB] {
        // Fetch from both sources concurrently
        async let yuhanasResult = fetchFromYuhonas()
        async let wrkoutResult = fetchFromWrkout()

        // Either source may fail; use what arrived, and log what didn't.
        let yuhanasExercises: [ExerciseDB]
        do { yuhanasExercises = try await yuhanasResult } catch {
            Self.logger.error("First exercise source failed: \(String(describing: error), privacy: .public)")
            yuhanasExercises = []
        }
        let wrkoutExercises: [ExerciseDB]
        do { wrkoutExercises = try await wrkoutResult } catch {
            Self.logger.error("Second exercise source failed: \(String(describing: error), privacy: .public)")
            wrkoutExercises = []
        }

        // Merge results - yuhonas first, then add unique wrkout exercises
        var allExercises = yuhanasExercises

        // Deduplicate by name (case-insensitive)
        var seenNames = Set(allExercises.map { $0.name.lowercased() })
        for exercise in wrkoutExercises {
            let normalizedName = exercise.name.lowercased()
            if !seenNames.contains(normalizedName) {
                allExercises.append(exercise)
                seenNames.insert(normalizedName)
            }
        }

        // If both sources failed, throw an error
        if allExercises.isEmpty {
            throw ExerciseServiceError.noData
        }

        return allExercises
    }

    // MARK: - Yuhonas (Primary Source)

    private func fetchFromYuhonas() async throws -> [ExerciseDB] {
        let (data, response) = try await URLSession.shared.data(from: yuhanasURL)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ExerciseServiceError.noData
        }

        return try await Task.detached(priority: .userInitiated) {
            let decoder = JSONDecoder()
            return try decoder.decode([ExerciseDB].self, from: data)
        }.value
    }

    // MARK: - Wrkout (Secondary Source)

    private func fetchFromWrkout() async throws -> [ExerciseDB] {
        // First, fetch the GitHub tree to get all exercise folder names
        let (treeData, treeResponse) = try await URLSession.shared.data(from: wrkoutTreeURL)

        guard let httpResponse = treeResponse as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ExerciseServiceError.noData
        }

        let tree = try JSONDecoder().decode(GitHubTree.self, from: treeData)

        // Extract exercise folder names (paths like "exercises/Ab_Roller" -> "Ab_Roller")
        let exerciseFolders = tree.tree
            .filter { $0.type == "tree" && $0.path.hasPrefix("exercises/") && !$0.path.contains("/images") }
            .compactMap { path -> String? in
                let components = path.path.split(separator: "/")
                guard components.count == 2 else { return nil }
                return String(components[1])
            }

        // One request per exercise, at most `maxConcurrentRequests` at a time.
        // (It used to start all of them at once: hundreds of simultaneous requests.)
        let maxConcurrentRequests = 8
        return await withTaskGroup(of: ExerciseDB?.self) { group in
            var pending = exerciseFolders.makeIterator()
            for _ in 0..<maxConcurrentRequests {
                guard let folderName = pending.next() else { break }
                group.addTask { await self.fetchWrkoutExercise(folderName: folderName) }
            }

            var exercises: [ExerciseDB] = []
            for await exercise in group {
                if let exercise = exercise {
                    exercises.append(exercise)
                }
                if let folderName = pending.next() {
                    group.addTask { await self.fetchWrkoutExercise(folderName: folderName) }
                }
            }
            return exercises
        }
    }

    private func fetchWrkoutExercise(folderName: String) async -> ExerciseDB? {
        guard let url = URL(string: "\(wrkoutExerciseBaseURL)/\(folderName)/exercise.json") else {
            return nil
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return nil
            }
            let wrkoutExercise = try JSONDecoder().decode(WrkoutExercise.self, from: data)
            return wrkoutExercise.toExerciseDB(folderName: folderName)
        } catch {
            return nil
        }
    }
}
