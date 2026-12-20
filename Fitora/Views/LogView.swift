import SwiftUI
import UIKit

struct LogView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @State private var selectedDate = Date()
    @State private var showingAddManual = false
    @State private var filteredWorkouts: [CompletedWorkout] = []

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Calendar Header with workout indicator
                VStack(spacing: 8) {
                    CustomCalendarView(
                        selectedDate: $selectedDate,
                        workoutDates: getWorkoutDates()
                    )
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "calendar_view", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")

                    // Workout indicator
                    if !workoutsForDate(selectedDate).isEmpty {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 8, height: 8)
                            Text("\(workoutsForDate(selectedDate).count) workout\(workoutsForDate(selectedDate).count == 1 ? "" : "s") logged")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.bottom, 8)
                    } else {
                        Spacer()
                            .frame(height: 4)
                    }
                }
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(16)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                    
                    // Routines for Selected Day
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Routines on \(formatDate(selectedDate))")
                                .font(.headline)
                            Spacer()
                            Button(action: { showingAddManual = true }) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                    .accessibilityLabel("Add Workout")
                            }
                            .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "add_manual_workout_button", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        
                        let workouts = filteredWorkouts
                    
                    if workouts.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.system(size: 40))
                                .foregroundColor(.secondary)
                            Text("No routines logged for this day")
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 200)
                    } else {
                        List {
                            ForEach(workouts) { workout in
                                WorkoutLogRow(viewModel: viewModel, workout: workout)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            viewModel.deleteWorkout(workout)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                }
                
                Spacer()
            }
            .navigationTitle("Routine Log")
            .sheet(isPresented: $showingAddManual) {
                AddManualWorkoutView(viewModel: viewModel, date: selectedDate)
            }
            .onAppear {
                updateFilteredWorkouts()
            }
            .onChange(of: selectedDate) { _ in
                updateFilteredWorkouts()
            }
            .onChange(of: viewModel.workoutHistory) { _ in
                updateFilteredWorkouts()
            }
        }
    }
    
    private func updateFilteredWorkouts() {
        filteredWorkouts = viewModel.workoutHistory.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
    
    private func workoutsForDate(_ date: Date) -> [CompletedWorkout] {
        viewModel.workoutHistory.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    private func getWorkoutDates() -> Set<DateComponents> {
        let calendar = Calendar.current
        var dateComponentsSet = Set<DateComponents>()

        for workout in viewModel.workoutHistory {
            let components = calendar.dateComponents([.year, .month, .day], from: workout.date)
            dateComponentsSet.insert(components)
        }

        return dateComponentsSet
    }
}

struct WorkoutLogRow: View {
    @ObservedObject var viewModel: FitoraViewModel
    var workout: CompletedWorkout
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.routineName)
                    .font(.headline)
                Text(workout.dayName ?? "Routine")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                if let duration = workout.duration {
                    Text(TimeFormat.clock(duration))
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                }
                Text("\(workout.exercises.count) exercises")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(formatTime(workout.date))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct AddManualWorkoutView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @Environment(\.dismiss) var dismiss
    var date: Date
    
    @State private var routineName = ""
    @State private var dayName = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Routine Details")) {
                    TextField("Routine Name", text: $routineName)
                        .focused($isFocused)
                    TextField("Day Name", text: $dayName)
                        .focused($isFocused)
                }
                
                Section {
                    Button("Add Routine") {
                        viewModel.addManualWorkout(date: date, routineName: routineName, dayName: dayName)
                        dismiss()
                    }
                    .disabled(routineName.isEmpty || dayName.isEmpty)
                }
            }
            .navigationTitle("Add Manual Routine")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isFocused = false
                    }
                }
            }
        }
    }
}

// MARK: - Custom Calendar View with Workout Highlights
struct CustomCalendarView: View {
    @Binding var selectedDate: Date
    let workoutDates: Set<DateComponents>
    @State private var currentMonth: Date = Date()

    private let calendar = Calendar.current
    private let daysOfWeek = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        VStack(spacing: 12) {
            // Month navigation header
            HStack {
                Button(action: { changeMonth(by: -1) }) {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.title3)
                        .foregroundColor(.blue)
                        .accessibilityLabel("Previous Month")
                }

                Spacer()

                Text(monthYearString(from: currentMonth))
                    .font(.headline)

                Spacer()

                Button(action: { changeMonth(by: 1) }) {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.title3)
                        .foregroundColor(.blue)
                        .accessibilityLabel("Next Month")
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)

            // Days of week header
            HStack(spacing: 4) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day)
                        .font(.caption2.bold())
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 4)

            // Calendar grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 4) {
                ForEach(getDaysInMonth(), id: \.self) { date in
                    if let date = date {
                        DayCell(
                            date: date,
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                            hasWorkout: hasWorkout(on: date),
                            isToday: calendar.isDateInToday(date),
                            isCurrentMonth: calendar.isDate(date, equalTo: currentMonth, toGranularity: .month)
                        )
                        .onTapGesture {
                            selectedDate = date
                        }
                    } else {
                        Color.clear
                            .frame(height: 36)
                    }
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
    }

    private func getDaysInMonth() -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: currentMonth),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }

        var days: [Date?] = []
        let monthStart = monthInterval.start
        let monthEnd = monthInterval.end

        // Get first day of the first week
        var currentDate = monthFirstWeek.start

        // Generate 42 days (6 weeks) to cover all possible month layouts
        for _ in 0..<42 {
            if currentDate < monthStart || currentDate >= monthEnd {
                days.append(nil) // Empty cell for days outside current month
            } else {
                days.append(currentDate)
            }
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }

        return days
    }

    private func hasWorkout(on date: Date) -> Bool {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return workoutDates.contains(components)
    }

    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }

    private func monthYearString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
}

struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let hasWorkout: Bool
    let isToday: Bool
    let isCurrentMonth: Bool

    var body: some View {
        ZStack {
            // Background circle for selected day
            if isSelected && isCurrentMonth {
                Circle()
                    .fill(Color.gray.opacity(0.3))
            }

            // Background for workout days (not selected)
            if hasWorkout && !isSelected && isCurrentMonth {
                Circle()
                    .fill(Color.green.opacity(0.15))
                    .overlay(
                        Circle()
                            .strokeBorder(Color.green.opacity(0.5), lineWidth: 1.5)
                    )
            }

            // Orange ring for today (when not selected)
            if isToday && !isSelected && isCurrentMonth {
                Circle()
                    .strokeBorder(Color.orange, lineWidth: 2)
            }

            // Day number
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.system(size: 14, weight: isSelected ? .semibold : (isToday || hasWorkout ? .medium : .regular)))
                .foregroundColor(textColor)
        }
        .frame(height: 36)
    }

    private var textColor: Color {
        if !isCurrentMonth {
            return .gray.opacity(0.4)
        } else if isToday {
            return .orange
        } else if hasWorkout {
            return .green
        } else {
            return .primary
        }
    }
}
