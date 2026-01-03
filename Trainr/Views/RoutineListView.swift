import SwiftUI

struct RoutineListView: View {
    @ObservedObject var viewModel: TrainrViewModel
    var filter: FilterType
    @State private var showingCopyAlert = false
    @State private var renamingRoutine: Routine?
    @State private var renamingDay: (WorkoutDay, Routine)?
    @State private var newName = ""
    @State private var expandedRoutines: Set<UUID> = []
    
    enum FilterType {
        case sample
        case custom
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                if filteredRoutines.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: filter == .sample ? "tray.fill" : "plus.circle")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary.opacity(0.3))
                        Text(filter == .sample ? "No sample programs available." : "No programs created yet.")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        if filter == .custom {
                            Text("Tap the + button on the Home screen to create your first workout program!")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 100)
                } else {
                    ForEach(filteredRoutines) { routine in
                        VStack(alignment: .leading, spacing: 0) {
                            let isExpandedBinding = Binding<Bool>(
                                get: { expandedRoutines.contains(routine.id) },
                                set: { isExpanded in
                                    if isExpanded {
                                        expandedRoutines.insert(routine.id)
                                    } else {
                                        expandedRoutines.remove(routine.id)
                                    }
                                }
                            )

                            DisclosureGroup(
                                isExpanded: isExpandedBinding,
                                content: {
                                    if routine.days.isEmpty {
                                        Text("No days added yet.")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                            .padding(.vertical, 8)
                                    } else {
                                        VStack(spacing: 8) {
                                            ForEach(routine.days) { day in
                                                NavigationLink(destination: RoutineDetailView(viewModel: viewModel, routineID: routine.id, dayID: day.id)) {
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
                                                            
                                                            Text(day.name)
                                                                .font(.system(.subheadline, design: .rounded).bold())
                                                                .foregroundColor(.primary)
                                                            
                                                            Spacer()
                                                            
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
                                                                    .buttonStyle(PlainButtonStyle())
                                                                    
                                                                    Button(action: {
                                                                        if let index = routine.days.firstIndex(where: { $0.id == day.id }) {
                                                                            viewModel.deleteDay(at: IndexSet(integer: index), from: routine)
                                                                        }
                                                                    }) {
                                                                        Image(systemName: "trash")
                                                                            .foregroundColor(.red.opacity(0.6))
                                                                            .font(.system(size: 14))
                                                                    }
                                                                    .buttonStyle(PlainButtonStyle())
                                                                }
                                                                .padding(.trailing, 4)
                                                            }
                                                        }
                                                        .padding(.horizontal, 12)
                                                        .padding(.vertical, 10)
                                                    }
                                                }
                                                .buttonStyle(PlainButtonStyle())
                                            }
                                        }
                                        .padding(.top, 12)
                                    }
                                },
                                label: {
                                    HStack(spacing: 16) {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(routine.name)
                                                .font(.system(.headline, design: .rounded).bold())
                                                .foregroundColor(.primary)
                                            if !routine.description.isEmpty {
                                                Text(routine.description)
                                                    .font(.system(.caption, design: .rounded))
                                                    .foregroundColor(.secondary)
                                                    .fixedSize(horizontal: false, vertical: true)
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
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                        
                                        if filter == .custom {
                                            HStack(spacing: 12) {
                                                Button(action: {
                                                    newName = routine.name
                                                    renamingRoutine = routine
                                                }) {
                                                    Image(systemName: "pencil.circle.fill")
                                                        .foregroundColor(.blue.opacity(0.8))
                                                        .font(.title3)
                                                }
                                                .buttonStyle(PlainButtonStyle())
                                                
                                                Button(action: {
                                                    viewModel.deleteRoutine(routine)
                                                }) {
                                                    Image(systemName: "trash.circle.fill")
                                                        .foregroundColor(.red.opacity(0.8))
                                                        .font(.title3)
                                                }
                                                .buttonStyle(PlainButtonStyle())
                                            }
                                            .onDrag {
                                                NSItemProvider(object: routine.id.uuidString as NSString)
                                            }
                                            .onDrop(of: ["public.text"], isTargeted: nil) { providers in
                                                if let provider = providers.first {
                                                    _ = provider.loadObject(ofClass: NSString.self) { ns, _ in
                                                        if let nsString = ns as? NSString, let idStr = nsString as String?, let uuid = UUID(uuidString: idStr) {
                                                            DispatchQueue.main.async {
                                                                if let from = viewModel.routines.firstIndex(where: { $0.id == uuid }),
                                                                   let to = viewModel.routines.firstIndex(where: { $0.id == routine.id }) {
                                                                    viewModel.moveRoutine(from: from, to: to)
                                                                }
                                                            }
                                                        }
                                                    }
                                                    return true
                                                }
                                                return false
                                            }
                                        }
                                    }
                                    .padding(.vertical, 8)
                                }
                            )
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(20)
                    }
                    if filter == .custom {
                        Color.clear.frame(height: 8)
                            .onDrop(of: ["public.text"], isTargeted: nil) { providers in
                                if let provider = providers.first {
                                    _ = provider.loadObject(ofClass: NSString.self) { ns, _ in
                                        if let nsString = ns as? NSString, let idStr = nsString as String?, let uuid = UUID(uuidString: idStr) {
                                            DispatchQueue.main.async {
                                                if let from = viewModel.routines.firstIndex(where: { $0.id == uuid }) {
                                                    viewModel.moveRoutine(from: from, to: viewModel.routines.count - 1)
                                                }
                                            }
                                        }
                                    }
                                    return true
                                }
                                return false
                            }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(filter == .sample ? "Sample Routines" : "My Routines")
        .background(Color(UIColor.systemBackground).ignoresSafeArea())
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
