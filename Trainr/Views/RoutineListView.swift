import SwiftUI

struct RoutineListView: View {
    @ObservedObject var viewModel: TrainrViewModel
    var filter: FilterType
    @State private var showingCopyAlert = false
    @State private var renamingRoutine: Routine?
    @State private var renamingDay: (WorkoutDay, Routine)?
    @State private var newName = ""
    
    enum FilterType {
        case sample
        case custom
    }
    
    var body: some View {
        List {
            ForEach(filteredRoutines) { routine in
                DisclosureGroup(
                    content: {
                        if routine.days.isEmpty {
                            Text("No days added yet.")
                                .font(.caption)
                                .foregroundColor(.gray)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(routine.days) { day in
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.blue.opacity(0.05))
                                    
                                    HStack(spacing: 16) {
                                        // Day Icon
                                        ZStack {
                                            Circle()
                                                .fill(Color.blue.opacity(0.1))
                                                .frame(width: 32, height: 32)
                                            Image(systemName: "bolt.fill")
                                                .foregroundColor(.blue)
                                                .font(.system(size: 14))
                                        }
                                        
                                        NavigationLink(destination: RoutineDetailView(viewModel: viewModel, routine: routine, day: day)) {
                                            HStack {
                                                Text(day.name)
                                                    .font(.system(.subheadline, design: .rounded).bold())
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Image(systemName: "chevron.right")
                                                    .font(.system(size: 12, weight: .bold))
                                                    .foregroundColor(.secondary.opacity(0.5))
                                            }
                                        }
                                        
                                        if filter == .custom {
                                            HStack(spacing: 12) {
                                                Button(action: {
                                                    newName = day.name
                                                    renamingDay = (day, routine)
                                                }) {
                                                    Image(systemName: "pencil")
                                                        .foregroundColor(.blue.opacity(0.6))
                                                        .font(.system(size: 14))
                                                }
                                                .buttonStyle(BorderlessButtonStyle())
                                                
                                                Button(action: {
                                                    if let index = routine.days.firstIndex(where: { $0.id == day.id }) {
                                                        viewModel.deleteDay(at: IndexSet(integer: index), from: routine)
                                                    }
                                                }) {
                                                    Image(systemName: "trash")
                                                        .foregroundColor(.red.opacity(0.6))
                                                        .font(.system(size: 14))
                                                }
                                                .buttonStyle(BorderlessButtonStyle())
                                            }
                                            .padding(.trailing, 4)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                }
                                .padding(.vertical, 4)
                                .listRowSeparator(.hidden)
                            }
                        }
                    },
                    label: {
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(routine.name)
                                    .font(.system(.headline, design: .rounded))
                                if !routine.description.isEmpty {
                                    Text(routine.description)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            
                            Spacer()
                            
                            if filter == .sample {
                                Button(action: {
                                    viewModel.copyRoutine(routine)
                                    showingCopyAlert = true
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.blue)
                                        .font(.title3)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                            }
                            
                            if filter == .custom {
                                Button(action: {
                                    newName = routine.name
                                    renamingRoutine = routine
                                }) {
                                    Image(systemName: "pencil.circle.fill")
                                        .foregroundColor(.blue.opacity(0.8))
                                        .font(.title3)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                                
                                Button(action: {
                                    viewModel.deleteRoutine(routine)
                                }) {
                                    Image(systemName: "trash.circle.fill")
                                        .foregroundColor(.red.opacity(0.8))
                                        .font(.title3)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                            }
                        }
                        .padding(.vertical, 8)
                    }
                )
            }
        }
        .navigationTitle(filter == .sample ? "Sample Routines" : "My Routines")
        .alert(isPresented: $showingCopyAlert) {
            Alert(title: Text("Success"), message: Text("Program added to My Routines"), dismissButton: .default(Text("OK")))
        }
        .sheet(item: $renamingRoutine) { routine in
            RenameSheet(title: "Rename Program", name: $newName) {
                viewModel.renameRoutine(routine, to: newName)
            }
        }
        .sheet(item: Binding(
            get: { renamingDay.map { IdentifiableDay(day: $0.0, routine: $0.1) } },
            set: { if $0 == nil { renamingDay = nil } }
        )) { item in
            RenameSheet(title: "Rename Day", name: $newName) {
                viewModel.renameDay(item.day, in: item.routine, to: newName)
            }
        }
    }
    
    var filteredRoutines: [Routine] {
        switch filter {
        case .sample:
            return viewModel.routines.filter { !$0.isCustom }
        case .custom:
            return viewModel.routines.filter { $0.isCustom }
        }
    }
}

struct IdentifiableDay: Identifiable {
    let id: UUID
    let day: WorkoutDay
    let routine: Routine
    
    init(day: WorkoutDay, routine: Routine) {
        self.id = day.id
        self.day = day
        self.routine = routine
    }
}

struct RenameSheet: View {
    let title: String
    @Binding var name: String
    let onSave: () -> Void
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                TextField("Name", text: $name)
                    .onAppear {
                        UITextField.appearance().clearButtonMode = .whileEditing
                    }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave()
                        presentationMode.wrappedValue.dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}
