import Foundation

extension Exercise {
    /// How many sets the summary reports as done.
    ///
    /// If any set has a weight, the exercise is weighted, so only sets with a
    /// weight count: a weighted set left empty wasn't lifted. If none has a
    /// weight (push-ups, pull-ups), every set counts. The summary used to show
    /// every set, so "3 sets" when only one had a weight (L1).
    var performedSetCount: Int {
        let weighted = sets.filter { ($0.weight ?? 0) > 0 }.count
        return weighted > 0 ? weighted : sets.count
    }

    /// "1 set", "3 sets".
    var performedSetsLabel: String {
        performedSetCount == 1 ? "1 set" : "\(performedSetCount) sets"
    }
}
