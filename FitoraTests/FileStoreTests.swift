import XCTest
@testable import Fitora

/// Unit tests of `FileStore` on its own.
final class FileStoreTests: FitoraTestCase {

    private struct Sample: Codable, Equatable {
        var name: String
        var values: [Double]
    }

    func testSaveThenLoadRoundTrips() {
        let value = Sample(name: "squat", values: [100, 102.5])
        store.save(value, to: "sample")
        XCTAssertEqual(store.load(Sample.self, from: "sample"), value)
    }

    func testMissingFileLoadsNilWithoutBackup() {
        XCTAssertNil(store.load(Sample.self, from: "missing"))
        XCTAssertEqual(store.backupFileNames(), [])
    }

    func testFilesRecordTheSchemaVersion() throws {
        store.save(Sample(name: "a", values: []), to: "sample")
        let data = try Data(contentsOf: storeDirectory.appendingPathComponent("sample.json"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["schemaVersion"] as? Int, FileStore.currentSchemaVersion)
        XCTAssertNotNil(json["data"])
    }

    func testFileFromNewerSchemaIsBackedUpNotRead() throws {
        let future = Data(#"{"schemaVersion": 99, "data": {"name": "x", "values": []}}"#.utf8)
        try future.write(to: storeDirectory.appendingPathComponent("sample.json"))

        XCTAssertNil(store.load(Sample.self, from: "sample"))
        XCTAssertEqual(store.backupData(named: "sample.newer-schema-v99.json"), future)
    }

    func testUnreadableFileIsBackedUpAndFirstBackupIsKept() throws {
        let first = Data("garbage 1".utf8)
        try first.write(to: storeDirectory.appendingPathComponent("sample.json"))
        XCTAssertNil(store.load(Sample.self, from: "sample"))

        try Data("garbage 2".utf8).write(to: storeDirectory.appendingPathComponent("sample.json"))
        XCTAssertNil(store.load(Sample.self, from: "sample"))

        XCTAssertEqual(store.backupData(named: "sample.unreadable.json"), first)
    }

    func testRemoveDeletesTheFile() {
        store.save(Sample(name: "a", values: []), to: "sample")
        store.remove("sample")
        XCTAssertFalse(store.exists("sample"))
    }

    /// M6: an existing file that can't be *read* (not just decoded), e.g. while
    /// iOS file protection keeps it locked, must not be treated as "no data".
    /// Otherwise the app starts empty and its next save destroys the real file.
    func testFileThatCannotBeReadIsNotOverwritten() throws {
        store.save(Sample(name: "real data", values: [1, 2, 3]), to: "sample")
        let url = storeDirectory.appendingPathComponent("sample.json")
        let original = try Data(contentsOf: url)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path) }

        XCTAssertNil(store.load(Sample.self, from: "sample"))
        store.save(Sample(name: "empty", values: []), to: "sample")

        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
        XCTAssertEqual(try Data(contentsOf: url), original,
                       "The save must be refused while the file couldn't be read")
    }
}
