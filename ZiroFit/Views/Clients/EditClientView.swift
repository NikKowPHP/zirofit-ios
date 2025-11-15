import SwiftUI

struct EditClientView: View {
    @ObservedObject var viewModel: ClientDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    @State private var showDeleteConfirmation = false
    
    var body: some View {
        NavigationView {
            Form {
                // Status Section
                Section(header: Text("Status")) {
                    Picker("Status", selection: $viewModel.status) {
                        ForEach(viewModel.statusOptions, id: \.self) { status in
                            Text(status.capitalized)
                                .tag(status)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                // Notes Section
                Section(header: Text("Notes")) {
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 100)
                }
                
                // Danger Zone
                Section {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Delete Client")
                            Spacer()
                        }
                    }
                } header: {
                    Text("Danger Zone")
                } footer: {
                    Text("Deleting a client will permanently remove their data.")
                }
            }
            .navigationTitle("Edit Client")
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
                            saveChanges()
                        }
                        .disabled(viewModel.status.isEmpty)
                    }
                }
            }
            .alert("Delete Client", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    Task {
                        if await viewModel.deleteClient() {
                            dismiss()
                        }
                    }
                }
            } message: {
                Text("Are you sure you want to delete this client? This action cannot be undone.")
            }
            .alert("Error", isPresented: .constant(viewModel.error != nil)) {
                Button("OK", role: .cancel) {
                    viewModel.error = nil
                }
            } message: {
                Text(viewModel.error?.localizedDescription ?? "An unknown error occurred")
            }
        }
    }
    
    private func saveChanges() {
        Task {
            isSaving = true
            let success = await viewModel.saveChanges()
            isSaving = false
            
            if success {
                dismiss()
            }
        }
    }
}

// MARK: - Preview

struct EditClientView_Previews: PreviewProvider {
    static var previews: some View {
        let client = Client(
            userId: "user123",
            trainerId: "trainer456",
            status: "active",
            notes: "Prefers morning workouts.",
            createdAt: Date().timeIntervalSince1970 - 86400 * 30,
            updatedAt: Date().timeIntervalSince1970
        )
        
        let viewModel = ClientDetailViewModel(client: client)
        
        return NavigationView {
            EditClientView(viewModel: viewModel)
        }
    }
}
