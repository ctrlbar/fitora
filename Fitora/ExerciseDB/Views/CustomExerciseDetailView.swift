import SwiftUI

struct CustomExerciseDetailView: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    let exercise: Exercise
    @Environment(\.dismiss) var dismiss
    @State private var showDeleteAlert = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Exercise Name Header
                VStack(spacing: 8) {
                    Text(exercise.name)
                        .font(.system(.title, design: .rounded).bold())
                        .multilineTextAlignment(.center)

                    if let target = exercise.target, !target.isEmpty {
                        Text(target)
                            .font(.subheadline)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)

                // Primary Muscle Section
                if let target = exercise.target, !target.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "figure.arms.open")
                                .font(.title3)
                                .foregroundColor(.blue)
                            Text("Primary Muscle")
                                .font(.headline)
                        }

                        Text(target)
                            .font(.body)
                            .foregroundColor(.primary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }

                // Notes Section
                if !exercise.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "note.text")
                                .font(.title3)
                                .foregroundColor(.blue)
                            Text("Notes")
                                .font(.headline)
                        }

                        Text(exercise.notes)
                            .font(.body)
                            .foregroundColor(.primary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }

                Spacer()
            }
            .padding(.bottom, 30)
        }
        .navigationTitle("Exercise Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showDeleteAlert = true }) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                        .accessibilityLabel("Delete Exercise")
                }
            }
        }
        .alert("Delete Exercise", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                fitoraViewModel.deleteCustomExercise(exercise)
                dismiss()
            }
        } message: {
            Text("Are you sure you want to delete '\(exercise.name)'? This action cannot be undone.")
        }
    }
}
