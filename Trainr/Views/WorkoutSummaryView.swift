import SwiftUI

struct WorkoutSummaryView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Celebration Header
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.1))
                                .frame(width: 100, height: 100)
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.yellow)
                        }

                        Text("Workout Complete!")
                            .font(.system(.largeTitle, design: .rounded).bold())

                        Text("Great job on finishing your workout.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "workout_summary", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                    
                    if let workout = viewModel.lastCompletedWorkout {
                        // Stats Card
                        VStack(spacing: 16) {
                            HStack {
                                SummaryStat(title: "Routine", value: workout.routineName, icon: "list.bullet.clipboard")
                                Divider().frame(height: 40)
                                SummaryStat(title: "Day", value: workout.dayName ?? "Workout", icon: "calendar")
                            }
                            
                            Divider()
                            
                            HStack {
                                SummaryStat(title: "Exercises", value: "\(workout.exercises.count)", icon: "figure.strengthtraining.traditional")
                                Divider().frame(height: 40)
                                SummaryStat(title: "Duration", value: viewModel.formatTime(workout.duration ?? 0), icon: "stopwatch")
                            }
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(20)
                        
                        // Exercise List
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Exercises Performed")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            ForEach(workout.exercises) { exercise in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(exercise.name)
                                            .font(.headline)
                                        Text("\(exercise.sets.count) sets")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if let target = exercise.target {
                                        Text(target)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.blue.opacity(0.1))
                                            .foregroundColor(.blue)
                                            .cornerRadius(8)
                                    }
                                }
                                .padding()
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)

                        // Personal Records Section
                        if !viewModel.lastPRRecords.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(spacing: 8) {
                                    Image(systemName: "star.fill")
                                        .font(.title2)
                                        .foregroundColor(.yellow)
                                    Text("Personal Records!")
                                        .font(.title3.bold())
                                }
                                .padding(.top, 8)

                                VStack(spacing: 12) {
                                    ForEach(viewModel.lastPRRecords) { pr in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(pr.exerciseName)
                                                    .font(.subheadline.bold())
                                                Text("Previous: \(formatWeight(pr.previousBest)) \(viewModel.weightUnit)")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }

                                            Spacer()

                                            VStack(alignment: .trailing, spacing: 4) {
                                                Text(formatWeight(pr.weight) + " \(viewModel.weightUnit)")
                                                    .font(.headline.bold())
                                                    .foregroundColor(.green)
                                                Text("+\(formatWeight(pr.improvement)) \(viewModel.weightUnit)")
                                                    .font(.caption.bold())
                                                    .foregroundColor(.green)
                                            }
                                        }
                                        .padding()
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color.yellow.opacity(0.1))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .stroke(Color.yellow.opacity(0.3), lineWidth: 2)
                                                )
                                        )
                                    }
                                }
                            }
                            .padding(.horizontal)
                            .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "pr_section", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                        }
                    }
                }
                .padding(.bottom, 30)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        viewModel.showWorkoutSummary = false
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    private func formatWeight(_ weight: Double) -> String {
        if floor(weight) == weight {
            return String(Int(weight))
        }
        return String(format: "%.1f", weight)
    }
}

struct SummaryStat: View {
    var title: String
    var value: String
    var icon: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .font(.caption)
            Text(value)
                .font(.headline)
                .lineLimit(1)
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
