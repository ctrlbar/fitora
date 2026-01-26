import SwiftUI

struct CardioDetailView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Cardio")
                    .font(.largeTitle.bold())

                Text("Metric: Time")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Text("Use Cardio to track duration-based workouts (running, cycling, rowing). Add entries by tapping Add Exercise from a workout day and selecting Cardio.")
                    .font(.body)

                Spacer()
            }
            .padding()
        }
        .navigationTitle("Cardio")
        .navigationBarTitleDisplayMode(.inline)
    }
}
