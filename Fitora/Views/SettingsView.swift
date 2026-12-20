import SwiftUI
import Charts

struct SettingsView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @State private var weightInput = ""
    @State private var heightInput = ""
    @State private var feetInput = ""
    @State private var inchesInput = ""
    @State private var ageInput = ""
    @State private var goalWeightInput = ""
    @State private var editingLog: BodyStatLog?
    @State private var isWeightGraphExpanded = false
    @State private var showingRefreshAlert = false
    @State private var selectedRange: GraphRange = .thirtyDays
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationView {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(spacing: 24) {
                        // Current Stats Card
                        VStack(spacing: 15) {
                            Text("Current Stats")
                                .font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id("settingsTop")

                        if viewModel.userProfile.hasOnboarded && viewModel.userProfile.weightHistory.isEmpty {
                            // Empty state - no stats entered yet
                            VStack(spacing: 12) {
                                Image(systemName: "chart.bar.doc.horizontal")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                Text("No stats recorded yet")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("Add your stats below to get started")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                        } else {
                            HStack {
                                StatBox(title: "Weight", value: String(format: "%.1f", viewModel.userProfile.currentWeight), unit: viewModel.weightUnit)
                                StatBox(title: "Body Fat", value: calculatedBodyFatDisplay, unit: calculatedBodyFatDisplay == "N/A" ? "" : "%")
                            }

                            HStack {
                                StatBox(title: "Height", value: viewModel.formatHeight(viewModel.userProfile.height), unit: "")
                                StatBox(title: "Age", value: "\(viewModel.userProfile.age)", unit: "yrs")
                            }

                            if let goal = viewModel.userProfile.goalWeight {
                                StatBox(title: "Goal Weight", value: String(format: "%.1f", goal), unit: viewModel.weightUnit)
                            }
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(20)
                    
                    // Update Stats
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Update Stats")
                            .font(.headline)
                            .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "update_stats_section", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                        
                        VStack(spacing: 16) {
                            if viewModel.userProfile.unitSystem == .metric {
                                TextField("Height (cm)", text: $heightInput)
                                    .keyboardType(.decimalPad)
                                    .padding(12)
                                    .background(Color(UIColor.tertiarySystemBackground))
                                    .cornerRadius(10)
                                    .focused($isFocused)
                            } else {
                                HStack {
                                    TextField("Ft", text: $feetInput)
                                        .keyboardType(.numberPad)
                                        .padding(12)
                                        .background(Color(UIColor.tertiarySystemBackground))
                                        .cornerRadius(10)
                                        .frame(width: 80)
                                        .focused($isFocused)
                                    
                                    TextField("In", text: $inchesInput)
                                        .keyboardType(.numberPad)
                                        .padding(12)
                                        .background(Color(UIColor.tertiarySystemBackground))
                                        .cornerRadius(10)
                                        .frame(width: 80)
                                        .focused($isFocused)
                                }
                            }
                            
                            TextField("Age", text: $ageInput)
                                .keyboardType(.numberPad)
                                .padding(12)
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(10)
                                .focused($isFocused)
                        }
                        
                        TextField("Weight (\(viewModel.weightUnit))", text: $weightInput)
                            .keyboardType(.decimalPad)
                            .padding(12)
                            .background(Color(UIColor.tertiarySystemBackground))
                            .cornerRadius(10)
                            .focused($isFocused)
                        
                        TextField("Goal Weight (\(viewModel.weightUnit))", text: $goalWeightInput)
                            .keyboardType(.decimalPad)
                            .padding(12)
                            .background(Color(UIColor.tertiarySystemBackground))
                            .cornerRadius(10)
                            .focused($isFocused)
                        
                        Button(action: {
                            var h = viewModel.userProfile.height
                            if viewModel.userProfile.unitSystem == .metric {
                                h = Double(heightInput) ?? viewModel.userProfile.height
                            } else {
                                if let f = Int(feetInput), let i = Int(inchesInput) {
                                    h = viewModel.cmFromFeetInches(feet: f, inches: i)
                                }
                            }

                            let a = Int(ageInput) ?? viewModel.userProfile.age
                            let w = Double(weightInput) ?? viewModel.userProfile.currentWeight
                            let gw = Double(goalWeightInput)

                            // Calculate body fat from height, weight, and age using BMI-based formula
                            let bf = calculateBodyFat(heightCm: h, weightKg: viewModel.userProfile.unitSystem == .metric ? w : w * 0.453592, age: a)

                            viewModel.updateUserStats(height: h, age: a, weight: w, bodyFat: bf)
                            if !goalWeightInput.isEmpty {
                                viewModel.updateGoalWeight(gw)
                            }

                            // Clear inputs
                            heightInput = ""
                            feetInput = ""
                            inchesInput = ""
                            ageInput = ""
                            weightInput = ""
                            goalWeightInput = ""
                        }) {
                            Text("Save Updates")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(20)
                    
                    // Unit System Picker
                    VStack(alignment: .leading) {
                        Text("Unit System")
                            .font(.headline)
                        
                        Picker("Unit System", selection: Binding(
                            get: { viewModel.userProfile.unitSystem },
                            set: { viewModel.setUnitSystem($0) }
                        )) {
                            Text("Metric (kg/cm)").tag(UnitSystem.metric)
                            Text("Imperial (lbs/in)").tag(UnitSystem.imperial)
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(20)

                    // Weight Graph & History
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Weight Progression")
                                .font(.headline)
                            Spacer()
                            Button(action: { isWeightGraphExpanded = true }) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.headline)
                                    .foregroundColor(.blue)
                                    .accessibilityLabel("Expand Chart")
                            }
                        }
                        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "weight_graph", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")

                        Picker("Range", selection: $selectedRange) {
                            ForEach(GraphRange.allCases) { range in
                                Text(range.rawValue).tag(range)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.bottom, 8)
                        
                        let filteredHistory = filterHistory(viewModel.userProfile.weightHistory, range: selectedRange)
                        
                        if filteredHistory.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "chart.line.downtrend.xyaxis")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary.opacity(0.3))
                                Text("No Data")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 200)
                            .background(Color.secondary.opacity(0.05))
                            .cornerRadius(15)
                        } else {
                            Chart(filteredHistory) { item in
                                LineMark(
                                    x: .value("Date", item.date),
                                    y: .value("Weight", item.value)
                                )
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(.blue)
                                
                                PointMark(
                                    x: .value("Date", item.date),
                                    y: .value("Weight", item.value)
                                )
                                .foregroundStyle(.blue)
                                
                                if let goal = viewModel.userProfile.goalWeight {
                                    RuleMark(
                                        y: .value("Goal", goal)
                                    )
                                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                                    .foregroundStyle(.green)
                                    .annotation(position: .top, alignment: .trailing) {
                                        Text("Goal: \(String(format: "%.1f", goal))")
                                            .font(.caption2)
                                            .foregroundColor(.green)
                                    }
                                }
                            }
                            .frame(height: 200)
                            .chartXScale(domain: {
                                let maxDate = max(Date(), filteredHistory.map { $0.date }.max() ?? Date())
                                if let days = selectedRange.days {
                                    let minDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
                                    return minDate...maxDate
                                } else {
                                    let minDate = filteredHistory.map { $0.date }.min() ?? Date()
                                    return minDate...maxDate
                                }
                            }())
                            .chartYScale(domain: (filteredHistory.map { $0.value }.min() ?? 0) * 0.9...(filteredHistory.map { $0.value }.max() ?? 100) * 1.1)
                            .chartXAxis {
                                AxisMarks(values: .automatic(desiredCount: 5))
                            }
                            
                            // History List with Edit
                            ForEach(viewModel.userProfile.weightHistory.indices.reversed(), id: \.self) { i in
                                let item = viewModel.userProfile.weightHistory[i]
                                Button(action: {
                                    editingLog = item
                                }) {
                                    HStack {
                                        Text(item.date, style: .date)
                                            .foregroundColor(.primary)
                                        Spacer()
                                        Text("\(String(format: "%.1f", item.value)) \(viewModel.weightUnit)")
                                            .foregroundColor(.primary)
                                        Image(systemName: "pencil")
                                            .foregroundColor(.blue)
                                    }
                                    .padding(.vertical, 5)
                                }
                                Divider()
                            }
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(20)

                    // App Maintenance
                    VStack(alignment: .leading, spacing: 16) {
                        Text("App Maintenance")
                            .font(.headline)

                        Button(action: {
                            viewModel.refreshSamplePrograms()
                            showingRefreshAlert = true
                        }) {
                            HStack {
                                Image(systemName: "arrow.clockwise.circle.fill")
                                Text("Refresh Sample Routines")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange.opacity(0.1))
                            .foregroundColor(.orange)
                            .cornerRadius(10)
                        }
                        .alert(isPresented: $showingRefreshAlert) {
                            Alert(title: Text("Refreshed"), message: Text("Sample routines have been reloaded."), dismissButton: .default(Text("OK")))
                        }

                        Button(action: {
                            viewModel.restartTutorial()
                        }) {
                            HStack {
                                Image(systemName: "questionmark.circle.fill")
                                Text("Replay Tutorial")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(10)
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(20)
                    .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "app_maintenance_section", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                }
                .padding()
            }
            .onChange(of: viewModel.currentTutorialStep?.id) { stepId in
                if stepId == "settings_intro" {
                    withAnimation {
                        scrollProxy.scrollTo("settingsTop", anchor: .top)
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(item: $editingLog) { log in
                EditWeightView(viewModel: viewModel, log: log, isPresented: Binding(
                    get: { editingLog != nil },
                    set: { if !$0 { editingLog = nil } }
                ))
            }
            .fullScreenCover(isPresented: $isWeightGraphExpanded) {
                ExpandedWeightChartView(viewModel: viewModel)
            }
            .toolbar {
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

    private func filterHistory(_ history: [BodyStatLog], range: GraphRange) -> [BodyStatLog] {
        guard let days = range.days else { return history }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return history.filter { $0.date >= cutoff }
    }

    private func calculateBodyFat(heightCm: Double, weightKg: Double, age: Int) -> Double {
        // Calculate BMI first
        let heightM = heightCm / 100.0
        guard heightM > 0 else { return 0 }
        let bmi = weightKg / (heightM * heightM)

        // Estimate body fat using BMI-based formula (average of male/female formulas)
        // Formula: Body Fat % = (1.20 × BMI) + (0.23 × Age) - 13.4
        let bodyFat = (1.20 * bmi) + (0.23 * Double(age)) - 13.4

        // Clamp to reasonable range
        return max(5, min(50, bodyFat))
    }

    private var calculatedBodyFatDisplay: String {
        let height = viewModel.userProfile.height
        let weight = viewModel.userProfile.currentWeight
        let age = viewModel.userProfile.age

        // Need valid height, weight, and age to calculate
        guard height > 0, weight > 0, age > 0 else {
            return "N/A"
        }

        // Convert weight to kg if using imperial
        let weightKg = viewModel.userProfile.unitSystem == .metric ? weight : weight * 0.453592

        let bodyFat = calculateBodyFat(heightCm: height, weightKg: weightKg, age: age)
        return String(format: "%.1f", bodyFat)
    }
}

struct ExpandedWeightChartView: View {
    @ObservedObject var viewModel: FitoraViewModel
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
                
                let filteredHistory = filterHistory(viewModel.userProfile.weightHistory, range: selectedRange)
                
                if filteredHistory.isEmpty {
                    Text("No Data")
                        .foregroundColor(.secondary)
                } else {
                    Chart(filteredHistory) { item in
                        LineMark(
                            x: .value("Date", item.date),
                            y: .value("Weight", item.value)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(.blue)
                        
                        PointMark(
                            x: .value("Date", item.date),
                            y: .value("Weight", item.value)
                        )
                        .foregroundStyle(.blue)
                        
                        if let goal = viewModel.userProfile.goalWeight {
                            RuleMark(
                                y: .value("Goal", goal)
                            )
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                            .foregroundStyle(.green)
                            .annotation(position: .top, alignment: .trailing) {
                                Text("Goal: \(String(format: "%.1f", goal))")
                                    .font(.caption2)
                                    .foregroundColor(.green)
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                    .chartXScale(domain: {
                        let maxDate = max(Date(), filteredHistory.map { $0.date }.max() ?? Date())
                        if let days = selectedRange.days {
                            let minDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
                            return minDate...maxDate
                        } else {
                            let minDate = filteredHistory.map { $0.date }.min() ?? Date()
                            return minDate...maxDate
                        }
                    }())
                    .chartYScale(domain: (filteredHistory.map { $0.value }.min() ?? 0) * 0.9...(filteredHistory.map { $0.value }.max() ?? 100) * 1.1)
                    .padding()
                }
            }
            .navigationTitle("Weight Progression")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
    
    private func filterHistory(_ history: [BodyStatLog], range: GraphRange) -> [BodyStatLog] {
        guard let days = range.days else { return history }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return history.filter { $0.date >= cutoff }
    }
}

struct EditWeightView: View {
    @ObservedObject var viewModel: FitoraViewModel
    var log: BodyStatLog
    @Binding var isPresented: Bool
    @State private var newValue = ""
    @State private var newDate = Date()
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Edit Weight")) {
                    TextField("Weight", text: $newValue)
                        .keyboardType(.decimalPad)
                        .focused($isFocused)
                    
                    DatePicker("Date", selection: $newDate, displayedComponents: .date)
                }
                
                Section {
                    Button("Delete Log") {
                        if let index = viewModel.userProfile.weightHistory.firstIndex(where: { $0.id == log.id }) {
                            viewModel.deleteWeightLog(at: IndexSet(integer: index))
                        }
                        isPresented = false
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Edit Log")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let val = Double(newValue),
                           let index = viewModel.userProfile.weightHistory.firstIndex(where: { $0.id == log.id }) {
                            viewModel.updateWeightLog(at: index, newValue: val, newDate: newDate)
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
                newValue = String(format: "%.1f", log.value)
                newDate = log.date
            }
        }
    }
}

struct StatBox: View {
    let title: String
    let value: String
    let unit: String
    
    var body: some View {
        VStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                Text(unit)
                    .font(.caption)
                    .fontWeight(.semibold)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(15)
    }
}
