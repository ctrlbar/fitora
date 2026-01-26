import SwiftUI

struct NewRoutineView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @Binding var isPresented: Bool
    
    @State private var routineName = ""
    @State private var routineDescription = ""
    @State private var days: [String] = ["Day 1"] // Start with one day
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Routine Details")) {
                    TextField("Routine Name (e.g., Upper Lower)", text: $routineName)
                    TextField("Description (Optional)", text: $routineDescription)
                }
                
                Section(header: Text("Days")) {
                    ForEach(days.indices, id: \.self) { index in
                        TextField("Day Name (e.g., Upper Body)", text: $days[index])
                    }
                    .onDelete { indices in
                        days.remove(atOffsets: indices)
                    }
                    
                    Button(action: {
                        days.append("Day \(days.count + 1)")
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Day")
                        }
                    }
                }
            }
            .navigationTitle("New Workout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveRoutine()
                        isPresented = false
                    }
                    .disabled(routineName.isEmpty || days.isEmpty)
                }
            }
        }
    }
    
    func saveRoutine() {
        // Create the routine (Program)
        viewModel.addRoutine(name: routineName, description: routineDescription)
        
        // Add days to the newly created routine
        // Since addRoutine appends to the end, we can get the last one.
        // A safer way would be to have addRoutine return the ID or object, but for now this works in single-user local context.
        if let lastRoutine = viewModel.routines.last {
            for dayName in days {
                if !dayName.isEmpty {
                    viewModel.addDay(to: lastRoutine, name: dayName)
                }
            }
        }
    }
}
