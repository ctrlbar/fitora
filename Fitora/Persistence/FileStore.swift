import Foundation
import os

/// Saves each collection of app data (routines, history, ...) as its own JSON
/// file, wrapped in an envelope that records the schema version.
///
/// Design notes (see docs/adr/0001-persistence.md):
/// - Writes are synchronous and atomic. The data is small (tens of KB), so
///   encoding on the main actor is cheap, and an atomic write means a crash
///   mid-save leaves either the old file or the new one, never half of each.
/// - Reads never lose data. A file that can't be decoded, or that was written
///   by a newer schema, is copied aside before `load` returns nil, so the next
///   save can't destroy the only copy.
final class FileStore {

    /// The schema version this build reads and writes.
    /// 1 was the v1.2 UserDefaults format; 2 is the first file-based format.
    /// 3 adds `Exercise.baseName`, so history follows an exercise across renames.
    /// Older files are read as they are: fields they lack get defaults when
    /// decoding (see `Exercise.init(from:)`), and the next save writes the
    /// current version. An older build that finds a newer file backs it up
    /// instead of overwriting it.
    static let currentSchemaVersion = 3

    let directory: URL
    private let fileManager = FileManager.default
    /// Files that exist but couldn't be read this session. Saving over them is
    /// refused: the app would be saving data that started from "nothing".
    private var unreadableFiles: Set<String> = []
    private static let logger = Logger(subsystem: "Fitora", category: "FileStore")

    init(directory: URL) {
        self.directory = directory
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            Self.logger.fault("Could not create store directory: \(String(describing: error), privacy: .public)")
        }
    }

    /// The app's real store: Application Support/Fitora.
    static func appDefault() -> FileStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return FileStore(directory: base.appendingPathComponent("Fitora", isDirectory: true))
    }

    // MARK: - Reading and writing

    /// Returns the value saved under `name`, or nil if there is none or it
    /// couldn't be read (in which case the file has been backed up).
    func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        let url = fileURL(name)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            // Exists but can't be read, e.g. iOS file protection before the first
            // unlock. It can't be backed up either, so protect it from saves (M6).
            Self.logger.fault("\(name, privacy: .public) exists but could not be read; saves to it are disabled: \(String(describing: error), privacy: .public)")
            unreadableFiles.insert(name)
            return nil
        }
        do {
            let header = try JSONDecoder().decode(EnvelopeHeader.self, from: data)
            guard header.schemaVersion <= Self.currentSchemaVersion else {
                backUp(data, of: name, reason: "newer-schema-v\(header.schemaVersion)")
                return nil
            }
            return try Self.decoder.decode(Envelope<T>.self, from: data).data
        } catch {
            Self.logger.error("\(name, privacy: .public) could not be decoded: \(String(describing: error), privacy: .public)")
            backUp(data, of: name, reason: "unreadable")
            return nil
        }
    }

    /// Saves `value` under `name`, replacing any previous value atomically.
    func save<T: Encodable>(_ value: T, to name: String) {
        guard !unreadableFiles.contains(name) else {
            Self.logger.error("Not saving \(name, privacy: .public): the existing file could not be read")
            return
        }
        do {
            let envelope = Envelope(schemaVersion: Self.currentSchemaVersion, data: value)
            try Self.encoder.encode(envelope).write(to: fileURL(name), options: [.atomic])
        } catch {
            Self.logger.error("Saving \(name, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }

    func remove(_ name: String) {
        let url = fileURL(name)
        guard fileManager.fileExists(atPath: url.path) else { return }
        do {
            try fileManager.removeItem(at: url)
        } catch {
            Self.logger.error("Removing \(name, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }

    func exists(_ name: String) -> Bool {
        fileManager.fileExists(atPath: fileURL(name).path)
    }

    /// Writes raw bytes next to the store's files, for keeping data we could not
    /// interpret. Existing backups are never replaced.
    func writeBackup(_ data: Data, named fileName: String) {
        let url = directory.appendingPathComponent("backups", isDirectory: true)
        try? fileManager.createDirectory(at: url, withIntermediateDirectories: true) // a failure shows in the write below
        let target = url.appendingPathComponent(fileName)
        guard !fileManager.fileExists(atPath: target.path) else { return }
        do {
            try data.write(to: target, options: [.atomic])
        } catch {
            Self.logger.fault("Backup \(fileName, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// The backups written so far, by file name.
    func backupFileNames() -> [String] {
        let url = directory.appendingPathComponent("backups", isDirectory: true)
        return ((try? fileManager.contentsOfDirectory(atPath: url.path)) ?? []).sorted()
    }

    func backupData(named fileName: String) -> Data? {
        try? Data(contentsOf: directory.appendingPathComponent("backups/\(fileName)"))
    }

    // MARK: - Private

    private func fileURL(_ name: String) -> URL {
        directory.appendingPathComponent("\(name).json")
    }

    private func backUp(_ data: Data, of name: String, reason: String) {
        writeBackup(data, named: "\(name).\(reason).json")
    }

    private struct EnvelopeHeader: Decodable {
        let schemaVersion: Int
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    private static let decoder = JSONDecoder()
}

/// The wrapper every store file is saved in: `{"schemaVersion": 3, "data": ...}`.
private struct Envelope<T> {
    let schemaVersion: Int
    let data: T
}

extension Envelope: Encodable where T: Encodable {}
extension Envelope: Decodable where T: Decodable {}

/// The names of the store's files, in one place.
enum StoreFile {
    static let routines = "routines"
    static let history = "history"
    static let profile = "profile"
    static let customExercises = "custom-exercises"
    static let activeWorkout = "active-workout"
    static let appState = "app-state"
}

/// Small app-wide values that used to be separate UserDefaults keys.
struct AppState: Codable, Equatable {
    var activeRoutineId: UUID?
    var sampleProgramsVersion: Int = 0
}
