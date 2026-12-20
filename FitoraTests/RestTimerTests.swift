import XCTest
@testable import Fitora

/// Tests of the rest timer (issue H6: it drifted, ignored +/-5 s while running,
/// and restarted at 0). The clock is injected, so tests move time explicitly.
@MainActor
final class RestTimerTests: XCTestCase {

    private final class FakeNotifications: RestNotificationScheduling {
        var scheduledIn: [TimeInterval] = []
        var cancelCount = 0
        func scheduleRestEnd(in seconds: TimeInterval) { scheduledIn.append(seconds) }
        func cancelRestEnd() { cancelCount += 1 }
    }

    private var now = Date(timeIntervalSinceReferenceDate: 1_000_000)
    private var notifications = FakeNotifications()
    private var completions = 0

    private func makeTimer() -> RestTimer {
        let timer = RestTimer(notifications: notifications, now: { [unowned self] in self.now },
                              usesSystemTimer: false)
        timer.onComplete = { [unowned self] in self.completions += 1 }
        return timer
    }

    private func advance(_ seconds: TimeInterval, _ timer: RestTimer) {
        now += seconds
        timer.tick()
    }

    func testRemainingTimeComesFromTheEndDateSoItCannotDrift() {
        let timer = makeTimer()
        timer.start()

        // Ticks may be late or skipped (e.g. while scrolling); time still adds up.
        now += 37.4
        timer.tick()

        XCTAssertEqual(timer.remaining, 60 - 37.4, accuracy: 0.001)
        XCTAssertTrue(timer.isRunning)
    }

    func testCompletesOnceAtTheEndAndSchedulesTheNotificationForThatTime() {
        let timer = makeTimer()
        timer.start()
        XCTAssertEqual(notifications.scheduledIn, [60])

        advance(59, timer)
        XCTAssertEqual(completions, 0)
        advance(2, timer)
        advance(1, timer)

        XCTAssertEqual(completions, 1)
        XCTAssertFalse(timer.isRunning)
    }

    func testPlusFiveWhileRunningMovesTheEndAndTheNotification() {
        let timer = makeTimer()
        timer.start()
        advance(10, timer)

        timer.adjust(by: 5)

        XCTAssertEqual(timer.remaining, 55, accuracy: 0.001)
        XCTAssertEqual(notifications.scheduledIn.last ?? 0, 55, accuracy: 0.001)
        advance(54, timer)
        XCTAssertEqual(completions, 0, "Must not end at the original time")
        advance(1.5, timer)
        XCTAssertEqual(completions, 1)
    }

    func testMinusFiveNeverGoesBelowFiveSeconds() {
        let timer = makeTimer()
        timer.setDuration(15)
        timer.start()
        advance(8, timer)

        timer.adjust(by: -5)
        timer.adjust(by: -5)

        XCTAssertEqual(timer.remaining, 5, accuracy: 0.001)
    }

    func testStartingAgainAfterCompletionUsesTheChosenLengthNotZero() {
        let timer = makeTimer()
        timer.setDuration(45)
        timer.start()
        advance(46, timer)
        XCTAssertEqual(completions, 1)

        timer.start()

        XCTAssertEqual(timer.remaining, 45, accuracy: 0.001)
        XCTAssertTrue(timer.isRunning)
    }

    func testAdjustingWhileStoppedChangesTheLength() {
        let timer = makeTimer()
        timer.adjust(by: 5)
        XCTAssertEqual(timer.duration, 65)
        XCTAssertEqual(timer.remaining, 65)
    }

    func testStopCancelsTheNotification() {
        let timer = makeTimer()
        timer.start()
        timer.stop()
        XCTAssertFalse(timer.isRunning)
        XCTAssertEqual(notifications.cancelCount, 1)
        XCTAssertEqual(timer.remaining, 60, "A stopped timer shows its length again")
    }

    func testTimeThatPassedInTheBackgroundCountsOnReturn() {
        let timer = makeTimer()
        timer.start()
        now += 300 // app suspended: no ticks at all
        timer.tick() // first tick after returning
        XCTAssertEqual(completions, 1)
    }
}

final class TimeFormatTests: XCTestCase {
    func testClockRoundsDownAndCountdownRoundsUp() {
        XCTAssertEqual(TimeFormat.clock(59.6), "00:59")
        XCTAssertEqual(TimeFormat.clock(3_599), "59:59")
        XCTAssertEqual(TimeFormat.clock(7_755), "2:09:15")
        XCTAssertEqual(TimeFormat.countdown(0.4), "00:01")
        XCTAssertEqual(TimeFormat.countdown(60), "01:00")
        XCTAssertEqual(TimeFormat.countdown(-3), "00:00")
    }
}
