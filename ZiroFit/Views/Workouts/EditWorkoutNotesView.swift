import SwiftUI

struct EditWorkoutNotesView: View {
    @ObservedObject var viewModel: WorkoutSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var notes: String
    @State private var isSaving = false
    
    init(viewModel: WorkoutSessionViewModel) {
        self.viewModel = viewModel
        self._notes = State(initialValue: viewModel.notes)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Workout Notes")) {
                    TextEditor(text: $notes)
                        .frame(minHeight: 200)
                }
                
                Section(footer: Text("Add notes about your workout, such as how you felt, what went well, or what to focus on next time.")) {
                    // Empty section for footer
                }
            }
            .navigationTitle("Workout Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            saveNotes()
                        }
                    }
                }
            }
        }
    }
    
    private func saveNotes() {
        isSaving = true
        viewModel.notes = notes
        
        Task {
            let success = await viewModel.saveChanges()
            isSaving = false
            
            if success {
                dismiss()
            }
        }
    }
}

// MARK: - Preview

struct EditWorkoutNotesView_Previews: PreviewProvider {
    static var previews: some View {
        let session = WorkoutSession(
            clientId: "client123",
            workoutTemplateId: "template123",
            status: "in_progress",
            startTime: Date(),
            endTime: nil,
            notes: "Focus on form and control. 60s rest between sets.",
            createdAt: Date().timeIntervalSince1970,
            updatedAt: Date().timeIntervalSince1970
        )
        
        let viewModel = WorkoutSessionViewModel(session: session)
        
        return NavigationView {
            EditWorkoutNotesView(viewModel: viewModel)
        }
    }
}
