import SwiftUI
import Charts

struct SettingsView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @State private var weightInput = ""
    @State private var bodyFatInput = ""
    @State private var heightInput = ""
    @State private var feetInput = ""
    @State private var inchesInput = ""
    @State private var ageInput = ""
    @State private var goalWeightInput = ""
    @State private var editingLog: BodyStatLog?
    @State private var isWeightGraphExpanded = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Current Stats Card
                    VStack(spacing: 15) {
                        Text("Current Stats")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        HStack {
                            StatBox(title: "Weight", value: String(format: "%.1f", viewModel.userProfile.currentWeight), unit: viewModel.weightUnit)
                            StatBox(title: "Body Fat", value: String(format: "%.1f", viewModel.userProfile.currentBodyFat), unit: "%")
                        }
                        
                        HStack {
                            StatBox(title: "Height", value: viewModel.formatHeight(viewModel.userProfile.height), unit: "")
                            StatBox(title: "Age", value: "\(viewModel.userProfile.age)", unit: "yrs")
                        }
                        
                        if let goal = viewModel.userProfile.goalWeight {
                            StatBox(title: "Goal Weight", value: String(format: "%.1f", goal), unit: viewModel.weightUnit)
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(20)
                    
                    // Update Stats
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Update Stats")
                            .font(.headline)
                        
                        VStack(spacing: 16) {
                            if viewModel.userProfile.unitSystem == .metric {
                                TextField("Height (cm)", text: $heightInput)
                                    .keyboardType(.decimalPad)
                                    .padding(12)
                                    .background(Color(UIColor.tertiarySystemBackground))
                                    .cornerRadius(10)
                            } else {
                                HStack {
                                    TextField("Ft", text: $feetInput)
                                        .keyboardType(.numberPad)
                                        .padding(12)
                                        .background(Color(UIColor.tertiarySystemBackground))
                                        .cornerRadius(10)
                                        .frame(width: 80)
                                    
                                    TextField("In", text: $inchesInput)
                                        .keyboardType(.numberPad)
                                        .padding(12)
                                        .background(Color(UIColor.tertiarySystemBackground))
                                        .cornerRadius(10)
                                        .frame(width: 80)
                                }
                            }
                            
                            TextField("Age", text: $ageInput)
                                .keyboardType(.numberPad)
                                .padding(12)
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(10)
                        }
                        
                        HStack {
                            TextField("Weight (\(viewModel.weightUnit))", text: $weightInput)
                                .keyboardType(.decimalPad)
                                .padding(12)
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(10)
                            
                            TextField("Body Fat %", text: $bodyFatInput)
                                .keyboardType(.decimalPad)
                                .padding(12)
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(10)
                        }
                        
                        TextField("Goal Weight (\(viewModel.weightUnit))", text: $goalWeightInput)
                            .keyboardType(.decimalPad)
                            .padding(12)
                            .background(Color(UIColor.tertiarySystemBackground))
                            .cornerRadius(10)
                        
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
                            let bf = Double(bodyFatInput) ?? viewModel.userProfile.currentBodyFat
                            let gw = Double(goalWeightInput)
                            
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
                            bodyFatInput = ""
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
                            }
                        }
                        
                        if viewModel.userProfile.weightHistory.isEmpty {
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
                            Chart(viewModel.userProfile.weightHistory) { item in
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
                            .chartXScale(domain: (viewModel.userProfile.weightHistory.map { $0.date }.min() ?? Date())...(viewModel.userProfile.weightHistory.map { $0.date }.max() ?? Date()))
                            .chartYScale(domain: (viewModel.userProfile.weightHistory.map { $0.value }.min() ?? 0) * 0.9...(viewModel.userProfile.weightHistory.map { $0.value }.max() ?? 100) * 1.1)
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
                }
                .padding()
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
        }
    }
}

struct ExpandedWeightChartView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack {
                if viewModel.userProfile.weightHistory.isEmpty {
                    Text("No Data")
                        .foregroundColor(.secondary)
                } else {
                    Chart(viewModel.userProfile.weightHistory) { item in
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
                    .chartXScale(domain: (viewModel.userProfile.weightHistory.map { $0.date }.min() ?? Date())...(viewModel.userProfile.weightHistory.map { $0.date }.max() ?? Date()))
                    .chartYScale(domain: (viewModel.userProfile.weightHistory.map { $0.value }.min() ?? 0) * 0.9...(viewModel.userProfile.weightHistory.map { $0.value }.max() ?? 100) * 1.1)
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
}

struct EditWeightView: View {
    @ObservedObject var viewModel: TrainrViewModel
    var log: BodyStatLog
    @Binding var isPresented: Bool
    @State private var newValue = ""
    @State private var newDate = Date()
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Edit Weight")) {
                    TextField("Weight", text: $newValue)
                        .keyboardType(.decimalPad)
                    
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
