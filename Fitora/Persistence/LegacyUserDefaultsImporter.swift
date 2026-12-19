import Foundation
import os

/// Moves data from the v1.2 storage format (JSON blobs in UserDefaults) into
/// the `FileStore`, once.
///
/// Safety rules, because this runs on real users' data:
/// - The UserDefaults values are left untouched, so a failed import can be
///   retried or recovered by hand. They can be deleted in a later release.
/// - A value that can't be decoded is copied byte for byte into the store's
///   backups folder instead of being dropped.
/// - The import is recorded by writing `app-state.json` last; until then, the
///   next launch simply imports again.
struct LegacyUserDefaultsImporter {

    let defaults: UserDefaults
    let store: FileStore

    private static let logger = Logger(subsystem: "Fitora", category: "Import")

    /// The v1.2 keys, and the file each one moves to.
    private enum LegacyKey {
        static let routines = "saved_routines"
        static let history = "workout_history"
        static let profile = "user_profile"
        static let customExercises = "custom_exercises"
        static let activeWorkout = "active_workout_session"
        static let activeRoutineId = "active_routine_id"
        static let sampleProgramsVersion = "sampleProgramsVersion"
    }

    /// Whether the store has already been set up (by an import or a fresh install).
    var isStoreInitialized: Bool { store.exists(StoreFile.appState) }

    /// Imports the legacy data if the store hasn't been set up yet.
    /// Returns true if anything was imported.
    @discardableResult
    func importIfNeeded() -> Bool {
        guard !isStoreInitialized else { return false }

        var importedAnything = false
        importedAnything = move([Routine].self, from: LegacyKey.routines, to: StoreFile.routines) || importedAnything
        importedAnything = move([CompletedWorkout].self, from: LegacyKey.history, to: StoreFile.history) || importedAnything
        importedAnything = move(UserProfile.self, from: LegacyKey.profile, to: StoreFile.profile) || importedAnything
        importedAnything = move([Exercise].self, from: LegacyKey.customExercises, to: StoreFile.customExercises) || importedAnything
        importedAnything = move(ActiveWorkoutSession.self, from: LegacyKey.activeWorkout, to: StoreFile.activeWorkout) || importedAnything

        var state = AppState()
        if let id = defaults.string(forKey: LegacyKey.activeRoutineId) {
            state.activeRoutineId = UUID(uuidString: id)
            importedAnything = true
        }
        state.sampleProgramsVersion = defaults.integer(forKey: LegacyKey.sampleProgramsVersion)

        // Written last: its presence means "the store is ready".
        store.save(state, to: StoreFile.appState)
        if importedAnything {
            Self.logger.info("Imported v1.2 data from UserDefaults")
        }
        return importedAnything
    }

    /// Copies one legacy value into the store. Returns true if a value existed.
    private func move<T: Codable>(_ type: T.Type, from key: String, to file: String) -> Bool {
        guard let data = defaults.data(forKey: key) else { return false }
        do {
            store.save(try JSONDecoder().decode(T.self, from: data), to: file)
        } catch {
            Self.logger.error("Legacy \(key, privacy: .public) could not be decoded; keeping a backup. \(String(describing: error), privacy: .public)")
            store.writeBackup(data, named: "legacy-\(key).json")
        }
        return true
    }
}
