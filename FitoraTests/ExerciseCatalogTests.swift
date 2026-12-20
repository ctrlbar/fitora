import XCTest
@testable import Fitora

/// Tests of the shared exercise library (issue H7: it was downloaded in full,
/// twice, on every launch, with no cache).
@MainActor
final class ExerciseCatalogTests: XCTestCase {

    /// Counts downloads; can be told to fail or to wait.
    private actor FakeFetcher: ExerciseFetching {
        var calls = 0
        var shouldFail = false
        var delayNanoseconds: UInt64 = 0
        let result: [ExerciseDB]

        init(result: [ExerciseDB]) { self.result = result }

        func setFailing(_ value: Bool) { shouldFail = value }
        func setDelay(_ value: UInt64) { delayNanoseconds = value }

        func fetchExercises() async throws -> [ExerciseDB] {
            calls += 1
            if delayNanoseconds > 0 { try? await Task.sleep(nanoseconds: delayNanoseconds) }
            if shouldFail { throw URLError(.notConnectedToInternet) }
            return result
        }
    }

    private var cacheURL: URL!
    private var now = Date(timeIntervalSinceReferenceDate: 2_000_000)

    override func setUp() {
        super.setUp()
        cacheURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FitoraTests-\(UUID().uuidString)/catalog.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: cacheURL.deletingLastPathComponent())
        super.tearDown()
    }

    private static func exercise(_ name: String, muscles: [String] = ["quadriceps"]) -> ExerciseDB {
        ExerciseDB(id: name, name: name, force: nil, level: "beginner", mechanic: nil, equipment: nil,
                   primaryMuscles: muscles, secondaryMuscles: [], instructions: [], category: "strength", images: [])
    }

    private func makeCatalog(_ fetcher: FakeFetcher) -> ExerciseCatalog {
        ExerciseCatalog(fetcher: fetcher, cacheURL: cacheURL, now: { [unowned self] in self.now })
    }

    func testTwoScreensLoadingAtOnceShareOneDownload() async {
        let fetcher = FakeFetcher(result: [Self.exercise("Squat")])
        await fetcher.setDelay(50_000_000)
        let catalog = makeCatalog(fetcher)

        async let first: Void = catalog.load()
        async let second: Void = catalog.load()
        _ = await (first, second)

        let calls = await fetcher.calls
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(catalog.exercises.map(\.name), ["Squat"])
    }

    func testNextLaunchUsesTheCacheWithoutDownloading() async {
        let firstFetcher = FakeFetcher(result: [Self.exercise("Squat")])
        await makeCatalog(firstFetcher).load()

        now += 60 * 60 // an hour later, a new launch
        let secondFetcher = FakeFetcher(result: [])
        let catalog = makeCatalog(secondFetcher)
        await catalog.load()

        let calls = await secondFetcher.calls
        XCTAssertEqual(calls, 0)
        XCTAssertEqual(catalog.exercises.map(\.name), ["Squat"])
    }

    func testWeekOldCacheIsRefreshed() async {
        await makeCatalog(FakeFetcher(result: [Self.exercise("Squat")])).load()

        now += ExerciseCatalog.maxCacheAge + 1
        let fetcher = FakeFetcher(result: [Self.exercise("Squat"), Self.exercise("Lunge")])
        let catalog = makeCatalog(fetcher)
        await catalog.load()

        let calls = await fetcher.calls
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(catalog.exercises.count, 2)
    }

    func testFailedRefreshKeepsTheCachedLibrary() async {
        await makeCatalog(FakeFetcher(result: [Self.exercise("Squat")])).load()

        now += ExerciseCatalog.maxCacheAge + 1
        let fetcher = FakeFetcher(result: [])
        await fetcher.setFailing(true)
        let catalog = makeCatalog(fetcher)
        await catalog.load()

        XCTAssertEqual(catalog.exercises.map(\.name), ["Squat"])
        XCTAssertNil(catalog.errorMessage, "Offline with a cache is not an error")
    }

    func testFailureWithoutCacheShowsAnError() async {
        let fetcher = FakeFetcher(result: [])
        await fetcher.setFailing(true)
        let catalog = makeCatalog(fetcher)

        await catalog.load()

        XCTAssertNotNil(catalog.errorMessage)
        XCTAssertFalse(catalog.isLoading)
    }

    func testSearchIgnoresSpacingHyphensAndWordOrder() {
        let all = [Self.exercise("Push-Ups", muscles: ["chest"]), Self.exercise("Barbell Squat")]
        XCTAssertEqual(ExerciseSearch.filter(all, by: "pushups").map(\.name), ["Push-Ups"])
        XCTAssertEqual(ExerciseSearch.filter(all, by: "squat barbell").map(\.name), ["Barbell Squat"])
        XCTAssertEqual(ExerciseSearch.filter(all, by: "chest").map(\.name), ["Push-Ups"])
        XCTAssertEqual(ExerciseSearch.filter(all, by: "").count, 2)
    }
}
