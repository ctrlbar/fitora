import SwiftUI
import UIKit

struct CreateCustomExerciseView: View {
    @ObservedObject var trainrViewModel: TrainrViewModel
    @Binding var isPresented: Bool

    @State private var name: String = ""
    @State private var category: String = "General"
    @State private var primaryMuscle: String = ""
    @State private var notes: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Exercise")) {
                    TextField("Name", text: $name)
                        .focused($focused)
                    TextField("Category", text: $category)
                    TextField("Primary muscle (optional)", text: $primaryMuscle)
                }

                Section(header: Text("Notes")) {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }

                Section {
                    Button("Create") {
                        let ex = Exercise(name: name.isEmpty ? "Custom Exercise" : name,
                                          category: category,
                                          target: primaryMuscle.isEmpty ? nil : primaryMuscle,
                                          notes: notes,
                                          sets: [])
                        trainrViewModel.addCustomExercise(ex)
                        isPresented = false
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("Create Custom Exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focused = false
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
        }
    }
}
