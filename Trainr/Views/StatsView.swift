import SwiftUI
import Charts

struct StatsView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @State private var selectedExercise: String?
    @State private var searchText = ""
    
    @State private var editingHistoryItem: (Date, Double)?
    
    var body: some View {
        NavigationView {
            VStack {
                if let selected = selectedExercise {
                    // Chart View
                    VStack {
                        HStack {
                            Button(action: { selectedExercise = nil }) {
                                HStack {
                                    Image(systemName: "chevron.left")
                                    Text("Back")
                                }
                            }
                            Spacer()
                            Text(selected)
                                .font(.headline)
                            Spacer()
                            // Placeholder for balance
                            Text("Back").hidden()
                        }
                        .padding()
                        
                        let history = viewModel.getExerciseHistory(name: selected)
                        
                        if history.isEmpty {
                            VStack(spacing: 20) {
                                Spacer()
                                Image(systemName: "chart.xyaxis.line")
                                    .font(.system(size: 50))
                                    .foregroundColor(.secondary.opacity(0.3))
                                Text("No Data")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.secondary)
                                Text("Complete a workout with this exercise to see your progress.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                Spacer()
                            }
                            .frame(maxWidth: .infinity)
                            .background(Color.secondary.opacity(0.05))
                            .cornerRadius(20)
                            .padding()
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
                            .frame(height: 300)
                            .chartXScale(domain: (history.map { $0.0 }.min() ?? Date())...(history.map { $0.0 }.max() ?? Date()))
                            .chartYScale(domain: (history.map { $0.1 }.min() ?? 0) * 0.9...(history.map { $0.1 }.max() ?? 100) * 1.1)
                            .chartXAxis {
                                AxisMarks(values: .automatic(desiredCount: 5))
                            }
                            .padding()
                            
                            List {
                                ForEach(history.indices.reversed(), id: \.self) { i in
                                    let item = history[i]
                                    Button(action: { editingHistoryItem = item }) {
                                        HStack {
                                            Text(item.0, style: .date)
                                                .foregroundColor(.primary)
                                            Spacer()
                                            Text("\(Int(item.1)) \(viewModel.weightUnit)")
                                                .fontWeight(.bold)
                                                .foregroundColor(.primary)
                                            Image(systemName: "pencil")
                                                .foregroundColor(.blue)
                                                .font(.caption)
                                        }
                                    }
                                }
                                .onDelete { offsets in
                                    viewModel.deleteHistoryItem(at: offsets, for: selected)
                                }
                            }
                        }
                    }
                    .sheet(item: Binding(
                        get: { editingHistoryItem.map { IdentifiableHistoryItem(date: $0.0, weight: $0.1) } },
                        set: { if $0 == nil { editingHistoryItem = nil } }
                    )) { item in
                        EditExerciseHistoryView(viewModel: viewModel, exerciseName: selected, item: item, isPresented: Binding(
                            get: { editingHistoryItem != nil },
                            set: { if !$0 { editingHistoryItem = nil } }
                        ))
                    }
                } else {
                    // Exercise List
                    List {
                        ForEach(filteredExercises, id: \.self) { exercise in
                            Button(action: { selectedExercise = exercise }) {
                                HStack {
                                    Text(exercise)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                    }
                    .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always))
                    .navigationTitle("Progress")
                }
            }
        }
    }
    
    var filteredExercises: [String] {
        let allExercises = ExerciseData.allExercises
        
        if searchText.isEmpty {
            return allExercises
        } else {
            return allExercises.filter { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }
}

struct IdentifiableHistoryItem: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}

struct EditExerciseHistoryView: View {
    @ObservedObject var viewModel: TrainrViewModel
    let exerciseName: String
    let item: IdentifiableHistoryItem
    @Binding var isPresented: Bool
    
    @State private var newWeight = ""
    @State private var newDate = Date()
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Edit Log")) {
                    TextField("Weight", text: $newWeight)
                        .keyboardType(.decimalPad)
                    
                    DatePicker("Date", selection: $newDate, displayedComponents: .date)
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
                            viewModel.updateHistoryItem(oldDate: item.date, newDate: newDate, newWeight: weight, for: exerciseName)
                        }
                        isPresented = false
                    }
                }
            }
            .onAppear {
                newWeight = String(format: "%.0f", item.weight)
                newDate = item.date
            }
        }
    }
}
