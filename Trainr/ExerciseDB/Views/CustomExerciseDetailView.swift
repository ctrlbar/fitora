import SwiftUI

struct CustomExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(exercise.name)
                    .font(.title.bold())

                Text(exercise.category.capitalized)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                if let target = exercise.target {
                    Text("Target: \(target)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                if !exercise.notes.isEmpty {
                    Divider()
                    Text(exercise.notes)
                        .font(.body)
                }

                Spacer()
            }
            .padding()
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
