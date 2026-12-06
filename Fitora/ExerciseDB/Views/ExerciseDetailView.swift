import SwiftUI
import Charts

struct ExerciseDetailView: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    let exercise: ExerciseDB
    
    @State private var editingHistoryWrapper: HistoryItemWrapper?
    @State private var isGraphExpanded = false
    @State private var selectedRange: GraphRange = .thirtyDays
    @State private var isAddingHistory = false
    @State private var selectedTab = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                imageGallery(exercise: exercise)
                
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

                    // Tab Picker
                    Picker("", selection: $selectedTab) {
                        Text("Instructions").tag(0)
                        Text("Progression").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.top, 8)

                    // Tab Content
                    if selectedTab == 0 {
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
                    } else {
                        progressionSection
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 30)
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingHistoryWrapper) { wrapper in
            EditExerciseHistoryView(
                fitoraViewModel: fitoraViewModel,
                exerciseName: exercise.name,
                item: (wrapper.date, wrapper.weight),
                isPresented: Binding(
                    get: { editingHistoryWrapper != nil },
                    set: { if !$0 { editingHistoryWrapper = nil } }
                )
            )
        }
        .fullScreenCover(isPresented: $isGraphExpanded) {
            ExpandedChartView(
                fitoraViewModel: fitoraViewModel,
                exerciseName: exercise.name,
                history: fitoraViewModel.getExerciseHistory(name: exercise.name)
            )
        }
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private func imageGallery(exercise: ExerciseDB) -> some View {
        TabView {
            ForEach(exercise.imageURLs, id: \.self) { url in
                GeometryReader { geometry in
                    CachedAsyncImage(url: url) {
                        ProgressView()
                    }
                    .aspectRatio(contentMode: .fit)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                }
            }
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
        .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
        .frame(height: 300)
    }
    
    @ViewBuilder
    private var progressionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Progression")
                    .font(.title2.bold())
                Spacer()
                HStack(spacing: 12) {
                    Button(action: { isAddingHistory = true }) {
                        Image(systemName: "plus")
                            .font(.headline)
                            .foregroundColor(.blue)
                    }

                    Button(action: { isGraphExpanded = true }) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.headline)
                            .foregroundColor(.blue)
                    }
                }
            }
            
            Picker("Range", selection: $selectedRange) {
                ForEach(GraphRange.allCases) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.bottom, 8)
            
            let allHistory: [(Date, Double)] = fitoraViewModel.getExerciseHistory(name: exercise.name)
            let history: [(Date, Double)] = filterHistory(allHistory, range: selectedRange)
            
            if history.isEmpty {
                emptyChartPlaceholder
            } else {
                chartWithHistory(history)
                historyList(history)
            }
        }
        .sheet(isPresented: $isAddingHistory) {
            AddExerciseHistoryView(
                fitoraViewModel: fitoraViewModel,
                exerciseName: exercise.name,
                isPresented: $isAddingHistory
            )
        }
    }
    
    @ViewBuilder
    private var emptyChartPlaceholder: some View {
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
    }
    
    @ViewBuilder
    private func chartWithHistory(_ history: [(Date, Double)]) -> some View {
        // Precompute and annotate types to help the type-checker
        let dates: [Date] = history.map { $0.0 }
        let weights: [Double] = history.map { $0.1 }
        let actualMax: Date = max(Date(), dates.max() ?? Date())
        let minDate: Date = {
            if let days = selectedRange.days {
                return Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
            } else {
                return dates.min() ?? Date()
            }
        }()
        let xDomain: ClosedRange<Date> = minDate...actualMax
        let yDomain: ClosedRange<Double> = {
            let minY = (weights.min() ?? 0) * 0.9
            let maxY = (weights.max() ?? 100) * 1.1
            return minY...maxY
        }()
        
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
        .chartXScale(domain: xDomain)
        .chartYScale(domain: yDomain)
        .padding(.bottom, 8)
    }
    
    @ViewBuilder
    private func historyList(_ history: [(Date, Double)]) -> some View {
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
                    Text("\(Int(item.1)) \(fitoraViewModel.weightUnit)")
                        .font(.subheadline.bold())
                    
                    Button(action: {
                        editingHistoryWrapper = HistoryItemWrapper(date: item.0, weight: item.1)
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
    
    // MARK: - Helpers
    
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
    @ObservedObject var fitoraViewModel: FitoraViewModel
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
                    TextField("Weight (\(fitoraViewModel.weightUnit))", text: $newWeight)
                        .keyboardType(.decimalPad)
                        .focused($isFocused)
                    
                    DatePicker("Date", selection: $newDate, displayedComponents: .date)
                }
                
                Section {
                    Button("Delete Entry") {
                        // Find the exact item in the flattened history and delete that entry
                        let history = fitoraViewModel.getExerciseHistory(name: exerciseName)
                        if let index = history.firstIndex(where: { $0.0 == item.0 && $0.1 == item.1 }) {
                            fitoraViewModel.deleteHistoryItem(at: IndexSet(integer: index), for: exerciseName)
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
                            fitoraViewModel.updateHistoryItem(oldDate: item.0, newDate: newDate, newWeight: weight, for: exerciseName)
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

struct AddExerciseHistoryView: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    let exerciseName: String
    @Binding var isPresented: Bool

    @State private var weightText: String = ""
    @State private var date: Date = Date()
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("New Entry")) {
                    TextField("Weight (\(fitoraViewModel.weightUnit))", text: $weightText)
                        .keyboardType(.decimalPad)
                        .focused($isFocused)

                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }

                Section {
                    Button("Add Entry") {
                        if let weight = Double(weightText) {
                            fitoraViewModel.addHistoryItem(date: date, exerciseName: exerciseName, weight: weight)
                        }
                        isPresented = false
                    }
                    .disabled(weightText.isEmpty)
                }
            }
            .navigationTitle("Add Entry")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isFocused = false }
                }
            }
            .onAppear { weightText = "" }
        }
    }
}

struct ExpandedChartView: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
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
                
                let filteredHistory: [(Date, Double)] = filterHistory(history, range: selectedRange)
                let dates: [Date] = filteredHistory.map { $0.0 }
                let weights: [Double] = filteredHistory.map { $0.1 }
                let actualMax: Date = max(Date(), dates.max() ?? Date())
                let minDate: Date = {
                    if let days = selectedRange.days {
                        return Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
                    } else {
                        return dates.min() ?? Date()
                    }
                }()
                let xDomain: ClosedRange<Date> = minDate...actualMax
                let yDomain: ClosedRange<Double> = {
                    let minY = (weights.min() ?? 0) * 0.9
                    let maxY = (weights.max() ?? 100) * 1.1
                    return minY...maxY
                }()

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
                .chartXScale(domain: xDomain)
                .chartYScale(domain: yDomain)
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
