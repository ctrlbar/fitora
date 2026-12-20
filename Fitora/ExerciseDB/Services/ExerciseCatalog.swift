import Combine
import Foundation
import os

/// Fetches the exercise library. A protocol so tests can count and control fetches.
nonisolated protocol ExerciseFetching: Sendable {
    func fetchExercises() async throws -> [ExerciseDB]
}

extension ExerciseService: ExerciseFetching {}

/// The app's one exercise library, shared by every screen that lists exercises.
///
/// Before (issue H7), each screen made its own `ExerciseViewModel`, and each one
/// downloaded the whole library on every app launch: one request to the first
/// source plus one request per exercise to the second, run all at once, with no
/// cache. Now:
/// - one shared instance, so two screens never download twice;
/// - concurrent `load()` calls share one download;
/// - the result is cached on disk and shown immediately on later launches;
/// - the cache is refreshed in the background once it is a week old;
/// - if a refresh fails, the cached library stays.
@MainActor
final class ExerciseCatalog: ObservableObject {

    @Published private(set) var exercises: [ExerciseDB] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    static let maxCacheAge: TimeInterval = 7 * 24 * 60 * 60

    private let fetcher: ExerciseFetching
    private let cacheURL: URL
    private let now: () -> Date
    private var inFlight: Task<Void, Never>?
    private var cacheDate: Date?
    private static let logger = Logger(subsystem: "Fitora", category: "ExerciseCatalog")

    init(fetcher: ExerciseFetching = ExerciseService(),
         cacheURL: URL = ExerciseCatalog.defaultCacheURL(),
         now: @escaping () -> Date = Date.init) {
        self.fetcher = fetcher
        self.cacheURL = cacheURL
        self.now = now
    }

    /// Caches/Fitora/exercise-catalog.json. The Caches folder is right for data
    /// that can be downloaded again: iOS may clear it, and it isn't backed up.
    nonisolated static func defaultCacheURL() -> URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return caches.appendingPathComponent("Fitora/exercise-catalog.json")
    }

    /// Makes the library available: from memory, then the disk cache, then the
    /// network. Safe to call from every screen's `.task`.
    func load() async {
        if exercises.isEmpty, let cached = readCache() {
            exercises = cached.exercises
            cacheDate = cached.fetchedAt
        }
        let isFresh = cacheDate.map { now().timeIntervalSince($0) < Self.maxCacheAge } ?? false
        guard !(isFresh && !exercises.isEmpty) else { return }
        await download()
    }

    /// Downloads again, for the retry button.
    func reload() async {
        await download()
    }

    private func download() async {
        if let inFlight {
            await inFlight.value
            return
        }
        let task = Task { [fetcher] in
            isLoading = exercises.isEmpty
            errorMessage = nil
            do {
                let fetched = try await fetcher.fetchExercises()
                exercises = fetched
                cacheDate = now()
                writeCache(fetched)
            } catch {
                Self.logger.error("Exercise download failed: \(String(describing: error), privacy: .public)")
                if exercises.isEmpty {
                    errorMessage = "Failed to load exercises: \(error.localizedDescription)"
                }
            }
            isLoading = false
        }
        inFlight = task
        await task.value
        inFlight = nil
    }

    // MARK: - Disk cache

    private struct Cache: Codable {
        var fetchedAt: Date
        var exercises: [ExerciseDB]
    }

    private func readCache() -> Cache? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil } // no cache yet
        do {
            return try JSONDecoder().decode(Cache.self, from: data)
        } catch {
            // Only a cache: it will be downloaded again.
            Self.logger.error("Exercise cache unreadable: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private func writeCache(_ exercises: [ExerciseDB]) {
        do {
            try FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(Cache(fetchedAt: now(), exercises: exercises))
            try data.write(to: cacheURL, options: [.atomic])
        } catch {
            Self.logger.error("Writing the exercise cache failed: \(String(describing: error), privacy: .public)")
        }
    }
}

/// Search over the library, shared by the screens that list exercises.
enum ExerciseSearch {

    static func filter(_ exercises: [ExerciseDB], by query: String) -> [ExerciseDB] {
        guard !query.isEmpty else { return exercises }
        let normalizedQuery = normalize(query)
        let words = query.lowercased().split(separator: " ").map(String.init)

        return exercises.filter { exercise in
            if exercise.name.localizedCaseInsensitiveContains(query) { return true }
            // Handles "Push Ups" vs "Pushups" vs "Push-Ups".
            let normalizedName = normalize(exercise.name)
            if normalizedName.contains(normalizedQuery) { return true }
            // All words present, in any order.
            let lowerName = exercise.name.lowercased()
            if words.allSatisfy({ lowerName.contains($0) || normalizedName.contains(normalize($0)) }) {
                return true
            }
            return exercise.primaryMuscles.contains {
                $0.localizedCaseInsensitiveContains(query) || normalize($0).contains(normalizedQuery)
            }
        }
    }

    /// Lowercased, without spaces, hyphens, underscores or apostrophes.
    static func normalize(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "'", with: "")
    }
}
