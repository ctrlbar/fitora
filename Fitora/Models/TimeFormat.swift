import Foundation

/// mm:ss formatting for the workout clock, durations and the rest countdown.
enum TimeFormat {
    /// Elapsed time, rounded down: 59.6 s is 00:59.
    static func clock(_ seconds: TimeInterval) -> String {
        mmss(Int(max(0, seconds)))
    }

    /// Time left, rounded up, so 0.4 s left shows 00:01 rather than 00:00.
    static func countdown(_ seconds: TimeInterval) -> String {
        mmss(Int(max(0, seconds).rounded(.up)))
    }

    private static func mmss(_ total: Int) -> String {
        String(format: "%02d:%02d", total / 60, total % 60)
    }
}
