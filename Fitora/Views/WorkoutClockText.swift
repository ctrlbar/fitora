import SwiftUI

/// The workout stopwatch text (mm:ss since `startDate`).
///
/// `TimelineView` redraws just this text once a second. Before, the view model
/// published a new elapsed time every second, which made every view observing
/// it (all four tabs) re-evaluate during a whole workout.
struct WorkoutClockText: View {
    let startDate: Date?

    var body: some View {
        TimelineView(.periodic(from: startDate ?? Date(), by: 1)) { context in
            Text(Self.format(context.date.timeIntervalSince(startDate ?? context.date)))
        }
    }

    static func format(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
