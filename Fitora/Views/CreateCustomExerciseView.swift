import SwiftUI
import UIKit

struct CreateCustomExerciseView: View {
    @ObservedObject var fitoraViewModel: FitoraViewModel
    @Binding var isPresented: Bool

    @State private var name: String = ""
    @State private var primaryMuscle: String = ""
    @State private var notes: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Exercise Details")) {
                    TextField("Name", text: $name)
                        .focused($focused)
                    TextField("Primary Muscle", text: $primaryMuscle)
                }

                Section(header: Text("Notes")) {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }

                Section {
                    Button("Create") {
                        let ex = Exercise(name: name.isEmpty ? "Custom Exercise" : name,
                                          category: "Custom",
                                          target: primaryMuscle.isEmpty ? nil : primaryMuscle,
                                          notes: notes,
                                          sets: [])
                        fitoraViewModel.addCustomExercise(ex)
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
