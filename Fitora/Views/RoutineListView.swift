import SwiftUI

struct RoutineListView: View {
    @ObservedObject var viewModel: FitoraViewModel
    var filter: FilterType
    @State private var showingCopyAlert = false
    @State private var renamingRoutine: Routine?
    @State private var renamingDay: (WorkoutDay, Routine)?
    @State private var newName = ""
    @State private var expandedRoutines: Set<UUID> = []
    @State private var draggingRoutineID: UUID?
    @State private var hoverRoutineIndex: Int?
    @State private var addingDayToRoutine: Routine?
    
    enum FilterType {
        case sample
        case custom
    }
    
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                if filteredRoutines.isEmpty {
                    let headerIcon = filter == .sample ? "tray.fill" : "plus.circle"
                    let headerText = filter == .sample ? "No sample routines available." : "No routines created yet."
                    VStack(spacing: 20) {
                        Image(systemName: headerIcon)
                            .font(.system(size: 50))
                            .foregroundColor(.secondary.opacity(0.3))
                        Text(headerText)
                            .font(.headline)
                            .foregroundColor(.secondary)
                        if filter == .custom {
                            Text("Tap the + button on the Home screen to create your first routine!")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 100)
                } else {
                    if filter == .sample {
                        // Show categorized sample programs
                        ForEach(ProgramCategory.allCases) { category in
                            let routinesInCategory = filteredRoutines.filter { $0.category == category }
                            if !routinesInCategory.isEmpty {
                                categorySection(category: category, routines: routinesInCategory)
                            }
                        }

                        // Show uncategorized programs (fallback for migration)
                        let uncategorizedRoutines = filteredRoutines.filter { $0.category == nil }
                        if !uncategorizedRoutines.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Other Routines")
                                    .font(.system(.title3, design: .rounded).bold())
                                    .foregroundColor(.primary)
                                    .padding(.horizontal, 4)

                                ForEach(uncategorizedRoutines) { routine in
                                    if let idx = filteredRoutines.firstIndex(where: { $0.id == routine.id }) {
                                        routineFullView(for: routine, idx: idx)
                                    }
                                }
                            }
                        }
                    } else {
                        // Show custom programs without categories
                        ForEach(filteredRoutines.indices, id: \.self) { idx in
                            routineFullView(for: filteredRoutines[idx], idx: idx)
                        }
                        let endDropBinding = Binding<Bool>(
                            get: { hoverRoutineIndex == filteredRoutines.count },
                            set: { hovering in
                                if hovering {
                                    hoverRoutineIndex = filteredRoutines.count
                                    if let dragging = draggingRoutineID {
                                        if let from = viewModel.routines.firstIndex(where: { $0.id == dragging }) {
                                            DispatchQueue.main.async {
                                                viewModel.moveRoutine(from: from, to: viewModel.routines.count - 1)
                                            }
                                        }
                                    }
                                } else {
                                    if hoverRoutineIndex == filteredRoutines.count { hoverRoutineIndex = nil }
                                }
                            }
                        )

                        Color.clear.frame(height: 1)
                            .onDrop(of: ["public.text"], isTargeted: endDropBinding) { _ in true }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(filter == .sample ? "Sample Routines" : "My Routines")
        .background(Color(UIColor.systemBackground).ignoresSafeArea())
        .alert(isPresented: $showingCopyAlert) {
            Alert(title: Text("Success"), message: Text("Routine added to My Routines"), dismissButton: .default(Text("OK")))
        }
        .onAppear {
            // Advance tutorial when user taps on Sample Workouts button
            if filter == .sample && viewModel.currentTutorialStep?.id == "programs_sample" {
                viewModel.advanceTutorialStep()
            }
        }
        .onChange(of: viewModel.currentTutorialStep?.id) { _ in
            if viewModel.currentTutorialStep?.id == "programs_create" {
                presentationMode.wrappedValue.dismiss()
            }
        }
        .sheet(item: $renamingRoutine) { routine in
            RenameSheet(title: "Rename Routine", name: $newName) {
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
        .sheet(item: $addingDayToRoutine) { routine in
            AddDaySheet(viewModel: viewModel, routine: routine)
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

    @ViewBuilder
    private func categorySection(category: ProgramCategory, routines: [Routine]) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Category Header
            HStack(spacing: 12) {
                Image(systemName: category.icon)
                    .font(.title2)
                    .foregroundColor(.blue)
                Text(category.displayName)
                    .font(.system(.title3, design: .rounded).bold())
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 4)

            // Routines in this category
            ForEach(routines) { routine in
                if let idx = filteredRoutines.firstIndex(where: { $0.id == routine.id }) {
                    routineFullView(for: routine, idx: idx)
                }
            }
        }
    }

    @ViewBuilder
    private func routineFullView(for routine: Routine, idx: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Drop target before each routine for hover-insert
            let dropTargetBinding = Binding<Bool>(
                get: { hoverRoutineIndex == idx },
                set: { hovering in
                    if hovering {
                        hoverRoutineIndex = idx
                        if let dragging = draggingRoutineID {
                            if let from = viewModel.routines.firstIndex(where: { $0.id == dragging }) {
                                if idx >= 0 && idx < filteredRoutines.count {
                                    let toRoutine = filteredRoutines[idx]
                                    if let to = viewModel.routines.firstIndex(where: { $0.id == toRoutine.id }), from != to {
                                        DispatchQueue.main.async {
                                            viewModel.moveRoutine(from: from, to: to)
                                        }
                                    }
                                }
                            }
                        }
                    } else {
                        if hoverRoutineIndex == idx { hoverRoutineIndex = nil }
                    }
                }
            )

            Color.clear.frame(height: 1)
                .onDrop(of: ["public.text"], isTargeted: dropTargetBinding) { _ in true }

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

            DisclosureGroup(isExpanded: isExpandedBinding) {
                routineDaysContent(for: routine)
            } label: {
                routineLabel(for: routine)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(20)
    }

    @ViewBuilder
    private func routineDaysContent(for routine: Routine) -> some View {
        VStack(spacing: 8) {
            if routine.days.isEmpty {
                Text("No days added yet.")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .padding(.vertical, 8)
            } else {
                ForEach(routine.days) { day in
                    NavigationLink(destination: RoutineDetailView(viewModel: viewModel, routineID: routine.id, dayID: day.id)) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.blue.opacity(0.05))

                            HStack(spacing: 16) {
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
                                                .accessibilityLabel("Rename Day")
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
                                                .accessibilityLabel("Delete Day")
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

            // Add Day button for custom routines
            if filter == .custom {
                Button(action: { addingDayToRoutine = routine }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Day")
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                }
                .padding(.top, 8)
            }
        }
        .padding(.top, 12)
    }

    @ViewBuilder
    private func routineLabel(for routine: Routine) -> some View {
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
                        .accessibilityLabel("Copy to My Routines")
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
                            .accessibilityLabel("Rename Routine")
                    }
                    .buttonStyle(PlainButtonStyle())

                    Button(action: {
                        viewModel.deleteRoutine(routine)
                    }) {
                        Image(systemName: "trash.circle.fill")
                            .foregroundColor(.red.opacity(0.8))
                            .font(.title3)
                            .accessibilityLabel("Delete Routine")
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .onDrag {
                    draggingRoutineID = routine.id
                    return NSItemProvider(object: routine.id.uuidString as NSString)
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

struct AddDaySheet: View {
    @ObservedObject var viewModel: FitoraViewModel
    let routine: Routine
    @State private var dayName = ""
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            Form {
                TextField("Day Name", text: $dayName)
            }
            .navigationTitle("Add Day")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        viewModel.addDay(to: routine, name: dayName)
                        dismiss()
                    }
                    .disabled(dayName.isEmpty)
                }
            }
        }
    }
}
