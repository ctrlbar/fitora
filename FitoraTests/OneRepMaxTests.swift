import XCTest
@testable import Fitora

/// Stage 0 smoke tests: prove the test pipeline works end to end.
///
/// `calculate1RM` is a pure formula (Epley: weight × (1 + reps / 30)), but it
/// currently lives inside `FitoraViewModel`, so each test has to build the whole
/// view model (which also starts loading UserDefaults). That coupling is a known
/// issue to be fixed when the domain logic is extracted in Stage 3.
///
/// `@MainActor` is needed because the app target sets
/// SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor, so `FitoraViewModel` is
/// main-actor isolated, while this test target is not.
@MainActor
final class OneRepMaxTests: XCTestCase {

    private var viewModel: FitoraViewModel!

    override func setUp() {
        super.setUp()
        viewModel = FitoraViewModel()
    }

    override func tearDown() {
        viewModel = nil
        super.tearDown()
    }

    func testZeroRepsGivesZero() {
        XCTAssertEqual(viewModel.calculate1RM(weight: 100, reps: 0), 0)
    }

    func testSingleRepReturnsTheWeightItself() {
        XCTAssertEqual(viewModel.calculate1RM(weight: 100, reps: 1), 100)
    }

    func testEpleyFormulaForMultipleReps() {
        // 100 × (1 + 10 / 30) = 133.33…
        XCTAssertEqual(viewModel.calculate1RM(weight: 100, reps: 10), 133.333, accuracy: 0.001)
    }
}
