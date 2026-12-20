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
            Text(TimeFormat.clock(context.date.timeIntervalSince(startDate ?? context.date)))
        }
    }
}
