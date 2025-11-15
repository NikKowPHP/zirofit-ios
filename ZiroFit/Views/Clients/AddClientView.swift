import SwiftUI
import WatermelonDB

struct AddClientView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authService: AuthService
    @State private var email = ""
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var dateOfBirth = Date()
    @State private var includeBirthday = false
    @State private var notes = ""
    @State private var status = "active"
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    let statusOptions = ["active", "inactive", "pending"]
    
    var body: some View {
        NavigationView {
            Form {
                // Client Information
                Section(header: Text("Client Information")) {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .disabled(isLoading)
                    
                    TextField("First Name", text: $firstName)
                        .textContentType(.givenName)
                        .disabled(isLoading)
                    
                    TextField("Last Name", text: $lastName)
                        .textContentType(.familyName)
                        .disabled(isLoading)
                }
                
                // Status
                Section(header: Text("Status")) {
                    Picker("Status", selection: $status) {
                        ForEach(statusOptions, id: \.self) { option in
                            Text(option.capitalized)
                                .tag(option)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .disabled(isLoading)
                }
                
                // Notes
                Section(header: Text("Notes (Optional)")) {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                        .disabled(isLoading)
                }
                
                Section(header: Text("Contact Details")) {
                    TextField("Phone (optional)", text: $phone)
                        .keyboardType(.phonePad)
                        .disabled(isLoading)
                    
                    Toggle("Add birthday", isOn: $includeBirthday.animation())
                    if includeBirthday {
                        DatePicker(
                            "Birthday",
                            selection: $dateOfBirth,
                            displayedComponents: .date
                        )
                        .disabled(isLoading)
                    }
                }
                
                // Error Message
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Client")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(isLoading)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if isLoading {
                        ProgressView()
                    } else {
                        Button("Add") {
                            HapticFeedback.medium.generate()
                            addClient()
                        }
                        .disabled(!isFormValid)
                    }
                }
            }
        }
    }
    
    private var isFormValid: Bool {
        !email.isEmpty && !firstName.isEmpty && !lastName.isEmpty
    }
    
    private func addClient() {
        guard isFormValid else { return }
        guard let trainerId = authService.currentUser?.id else {
            errorMessage = "No authenticated trainer found"
            return
        }
        
        errorMessage = nil
        isLoading = true
        
        Task {
            do {
                // First, create or find the user
                var clientUser: User?
                
                // Try to find existing user by email
                clientUser = try? await User.findByEmail(email)
                
                // If user doesn't exist, create them
                if clientUser == nil {
                    clientUser = try await User.create(
                        email: email,
                        firstName: firstName,
                        lastName: lastName,
                        role: "USER"
                    )
                }
                
                guard let user = clientUser else {
                    throw NSError(domain: "AddClient", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed to create user"])
                }
                
                // Create client relationship
                _ = try await Client.create(
                    userId: user.id,
                    trainerId: trainerId,
                    name: fullName,
                    email: email,
                    phone: phone.isEmpty ? nil : phone,
                    dateOfBirth: includeBirthday ? dateOfBirth : nil,
                    status: status,
                    notes: notes.isEmpty ? nil : notes
                )
                
                // Trigger sync
                await SyncService.shared.sync()
                
                // Close the view
                await MainActor.run {
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
    
    private var fullName: String {
        [firstName, lastName]
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

struct AddClientView_Previews: PreviewProvider {
    static var previews: some View {
        AddClientView()
            .environmentObject(AuthService.shared)
    }
}

