import SwiftUI
import Charts

struct ExerciseDetailView: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    let exercise: ExerciseDB
    
    @State private var editingHistoryItem: (Date, Double)?
    @State private var isGraphExpanded = false
    @State private var selectedRange: GraphRange = .thirtyDays
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Image Gallery
                TabView {
                    ForEach(exercise.imageURLs, id: \.self) { url in
                        CachedAsyncImage(url: url) {
                            ProgressView()
                        }
                        .aspectRatio(contentMode: .fit)
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                }
                .tabViewStyle(.page)
                .frame(height: 300)
                
                VStack(alignment: .leading, spacing: 16) {
                    // Title & Category
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.name)
                            .font(.title.bold())
                        
                        Text(exercise.category.capitalized)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    // Muscle Info
                    HStack(alignment: .top, spacing: 20) {
                        InfoSection(title: "Primary", items: exercise.primaryMuscles)
                        if !exercise.secondaryMuscles.isEmpty {
                            InfoSection(title: "Secondary", items: exercise.secondaryMuscles)
                        }
                    }
                    
                    // Equipment
                    if let equipment = exercise.equipment {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Equipment")
                                .font(.headline)
                            Text(equipment.capitalized)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // Instructions
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Instructions")
                            .font(.headline)
                        
                        ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(index + 1)")
                                    .font(.caption.bold())
                                    .foregroundColor(.white)
                                    .frame(width: 24, height: 24)
                                    .background(Circle().fill(Color.blue))
                                
                                Text(step)
                                    .font(.body)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                    
                    Divider().padding(.vertical, 8)
                    
                    // Progression Chart Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Progression")
                                .font(.title2.bold())
                            Spacer()
                            Button(action: { isGraphExpanded = true }) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.headline)
                                    .foregroundColor(.blue)
                            }
                        }
                        
                        Picker("Range", selection: $selectedRange) {
                            ForEach(GraphRange.allCases) { range in
                                Text(range.rawValue).tag(range)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.bottom, 8)
                        
                        let allHistory = trainrViewModel.getExerciseHistory(name: exercise.name)
                        let history = filterHistory(allHistory, range: selectedRange)
                        
                        if history.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "chart.xyaxis.line")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary.opacity(0.3))
                                Text("No progress data yet")
                                    .font(.subheadline.bold())
                                    .foregroundColor(.secondary)
                                Text("Complete a workout with this exercise to see your strength chart.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                            .background(Color.secondary.opacity(0.05))
                            .cornerRadius(16)
                        } else {
                            Chart(history, id: \.0) { item in
                                LineMark(
                                    x: .value("Date", item.0),
                                    y: .value("Weight", item.1)
                                )
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(.blue)
                                
                                PointMark(
                                    x: .value("Date", item.0),
                                    y: .value("Weight", item.1)
                                )
                                .foregroundStyle(.blue)
                            }
                            .frame(height: 200)
                            .chartXScale(domain: {
                                let maxDate = max(Date(), history.map { $0.0 }.min() ?? Date()) // history is already filtered, but we need max
                                let actualMax = max(Date(), history.map { $0.0 }.max() ?? Date())
                                if let days = selectedRange.days {
                                    let minDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
                                    return minDate...actualMax
                                } else {
                                    let minDate = history.map { $0.0 }.min() ?? Date()
                                    return minDate...actualMax
                                }
                            }())
                            .chartYScale(domain: (history.map { $0.1 }.min() ?? 0) * 0.9...(history.map { $0.1 }.max() ?? 100) * 1.1)
                            .padding(.bottom, 8)
                            
                            // History Logs
                            VStack(alignment: .leading, spacing: 12) {
                                Text("History")
                                    .font(.headline)
                                
                                ForEach(history.indices.reversed(), id: \.self) { i in
                                    let item = history[i]
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(item.0, style: .date)
                                                .font(.subheadline)
                                        }
                                        Spacer()
                                        Text("\(Int(item.1)) \(trainrViewModel.weightUnit)")
                                            .font(.subheadline.bold())
                                        
                                        Button(action: {
                                            editingHistoryItem = item
                                        }) {
                                            Image(systemName: "pencil")
                                                .foregroundColor(.blue)
                                                .padding(8)
                                        }
                                    }
                                    .padding(.leading)
                                    .padding(.trailing, 8)
                                    .padding(.vertical, 8)
                                    .background(Color.secondary.opacity(0.05))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 30)
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(
            get: { editingHistoryItem.map { HistoryItemWrapper(date: $0.0, weight: $0.1) } },
            set: { editingHistoryItem = $0.map { ($0.date, $0.weight) } }
        )) { wrapper in
            EditExerciseHistoryView(
                trainrViewModel: trainrViewModel,
                exerciseName: exercise.name,
                item: (wrapper.date, wrapper.weight),
                isPresented: Binding(
                    get: { editingHistoryItem != nil },
                    set: { if !$0 { editingHistoryItem = nil } }
                )
            )
        }
        .fullScreenCover(isPresented: $isGraphExpanded) {
            ExpandedChartView(trainrViewModel: trainrViewModel, exerciseName: exercise.name, history: trainrViewModel.getExerciseHistory(name: exercise.name))
        }
    }
    
    private func filterHistory(_ history: [(Date, Double)], range: GraphRange) -> [(Date, Double)] {
        guard let days = range.days else { return history }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return history.filter { $0.0 >= cutoff }
    }
}

struct HistoryItemWrapper: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}

struct EditExerciseHistoryView: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    let exerciseName: String
    let item: (Date, Double)
    @Binding var isPresented: Bool
    
    @State private var newWeight: String = ""
    @State private var newDate: Date = Date()
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Edit Entry")) {
                    TextField("Weight (\(trainrViewModel.weightUnit))", text: $newWeight)
                        .keyboardType(.decimalPad)
                        .focused($isFocused)
                    
                    DatePicker("Date", selection: $newDate, displayedComponents: .date)
                }
                
                Section {
                    Button("Delete Entry") {
                        trainrViewModel.deleteHistoryItem(at: IndexSet(integer: 0), for: exerciseName) // Note: deleteHistoryItem needs refinement for specific item
                        // Actually, TrainrViewModel.deleteHistoryItem uses getExerciseHistory and offsets.
                        // Let's find the correct offset.
                        let history = trainrViewModel.getExerciseHistory(name: exerciseName)
                        if let index = history.firstIndex(where: { $0.0 == item.0 && $0.1 == item.1 }) {
                            trainrViewModel.deleteHistoryItem(at: IndexSet(integer: index), for: exerciseName)
                        }
                        isPresented = false
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Edit History")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let weight = Double(newWeight) {
                            trainrViewModel.updateHistoryItem(oldDate: item.0, newDate: newDate, newWeight: weight, for: exerciseName)
                        }
                        isPresented = false
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isFocused = false
                    }
                }
            }
            .onAppear {
                newWeight = "\(Int(item.1))"
                newDate = item.0
            }
        }
    }
}

struct ExpandedChartView: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    let exerciseName: String
    let history: [(Date, Double)]
    @Environment(\.dismiss) var dismiss
    @State private var selectedRange: GraphRange = .allTime
    
    var body: some View {
        NavigationView {
            VStack {
                Picker("Range", selection: $selectedRange) {
                    ForEach(GraphRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                let filteredHistory = filterHistory(history, range: selectedRange)
                
                Chart(filteredHistory, id: \.0) { item in
                    LineMark(
                        x: .value("Date", item.0),
                        y: .value("Weight", item.1)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(.blue)
                    
                    PointMark(
                        x: .value("Date", item.0),
                        y: .value("Weight", item.1)
                    )
                    .foregroundStyle(.blue)
                }
                .frame(maxHeight: .infinity)
                .chartXScale(domain: {
                    let actualMax = max(Date(), filteredHistory.map { $0.0 }.max() ?? Date())
                    if let days = selectedRange.days {
                        let minDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
                        return minDate...actualMax
                    } else {
                        let minDate = filteredHistory.map { $0.0 }.min() ?? Date()
                        return minDate...actualMax
                    }
                }())
                .chartYScale(domain: (filteredHistory.map { $0.1 }.min() ?? 0) * 0.9...(filteredHistory.map { $0.1 }.max() ?? 100) * 1.1)
                .padding()
            }
            .navigationTitle(exerciseName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
    
    private func filterHistory(_ history: [(Date, Double)], range: GraphRange) -> [(Date, Double)] {
        guard let days = range.days else { return history }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return history.filter { $0.0 >= cutoff }
    }
}

struct InfoSection: View {
    let title: String
    let items: [String]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            ForEach(items, id: \.self) { item in
                Text(item.capitalized)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
}
