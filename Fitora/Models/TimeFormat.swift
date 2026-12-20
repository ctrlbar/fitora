import Foundation

/// mm:ss formatting for the workout clock, durations and the rest countdown.
enum TimeFormat {
    /// Elapsed time, rounded down: 59.6 s is 00:59. From an hour on it shows
    /// hours (1:05:09); "129:15" was too wide for the workout bar and wrapped.
    static func clock(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        guard total >= 3600 else { return mmss(total) }
        return String(format: "%d:%02d:%02d", total / 3600, total % 3600 / 60, total % 60)
    }

    /// Time left, rounded up, so 0.4 s left shows 00:01 rather than 00:00.
    static func countdown(_ seconds: TimeInterval) -> String {
        mmss(Int(max(0, seconds).rounded(.up)))
    }

    private static func mmss(_ total: Int) -> String {
        String(format: "%02d:%02d", total / 60, total % 60)
    }
}
