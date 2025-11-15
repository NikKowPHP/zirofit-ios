import SwiftUI

struct CreateBookingView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var authService: AuthService
    
    let selectedDate: Date
    
    @State private var bookingType: BookingType = .booking
    @State private var title = ""
    @State private var description = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var location = ""
    @State private var notes = ""
    @State private var selectedClientId: String?
    @State private var selectedTemplateId: String?
    @State private var clients: [User] = []
    @State private var templates: [WorkoutTemplate] = []
    @State private var isLoading = false
    
    enum BookingType {
        case booking
        case workoutSession
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Type selection
                Section {
                    Picker("Type", selection: $bookingType) {
                        Text("Booking").tag(BookingType.booking)
                        Text("Workout Session").tag(BookingType.workoutSession)
                    }
                }
                
                // Client selection
                Section("Client") {
                    Picker("Client", selection: $selectedClientId) {
                        Text("Select a client").tag(nil as String?)
                        ForEach(clients) { client in
                            Text(client.fullName.isEmpty ? client.email : client.fullName)
                                .tag(client.id as String?)
                        }
                    }
                }
                
                // Title
                Section("Title") {
                    TextField("Title", text: $title)
                }
                
                // Description
                Section("Description") {
                    TextEditor(text: $description)
                        .frame(height: 100)
                }
                
                // Date and time
                Section("Date & Time") {
                    DatePicker("Start", selection: $startDate, displayedComponents: [.date, .hourAndMinute])
                    DatePicker("End", selection: $endDate, displayedComponents: [.date, .hourAndMinute])
                }
                
                // Location (for bookings only)
                if bookingType == .booking {
                    Section("Location") {
                        TextField("Location (optional)", text: $location)
                    }
                }
                
                // Workout template (for workout sessions only)
                if bookingType == .workoutSession {
                    Section("Workout Template") {
                        Picker("Template", selection: $selectedTemplateId) {
                            Text("None").tag(nil as String?)
                            ForEach(templates) { template in
                                Text(template.name).tag(template.id as String?)
                            }
                        }
                    }
                }
                
                // Notes
                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }
            }
            .navigationTitle("New \(bookingType == .booking ? "Booking" : "Session")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        Task {
                            await createItem()
                        }
                    }
                    .disabled(!isValid)
                }
            }
            .task {
                await loadData()
                // Set initial dates based on selected date
                startDate = selectedDate
                endDate = Calendar.current.date(byAdding: .hour, value: 1, to: selectedDate) ?? selectedDate
            }
        }
    }
    
    private var isValid: Bool {
        !title.isEmpty &&
        selectedClientId != nil &&
        startDate < endDate
    }
    
    private func loadData() async {
        isLoading = true
        
        // Load clients
        if let userId = authService.currentUser?.id {
            do {
                if authService.currentUser?.isTrainer == true {
                    // Load trainer's clients
                    let clientRecords = try await Client.findByTrainer(userId)
                    clients = try await withThrowingTaskGroup(of: User?.self) { group in
                        var users: [User] = []
                        for client in clientRecords {
                            group.addTask {
                                try? await client.getUser()
                            }
                        }
                        for try await user in group {
                            if let user = user {
                                users.append(user)
                            }
                        }
                        return users
                    }
                } else {
                    // Load user's trainer
                    if let client = try? await Client.findByUser(userId),
                       let trainer = try? await client.getTrainer() {
                        clients = [trainer]
                    }
                }
            } catch {
                print("Error loading clients: \(error)")
            }
            
            // Load templates
            do {
                templates = try await WorkoutTemplate.findByCreator(userId)
                templates += try await WorkoutTemplate.findPublicTemplates()
            } catch {
                print("Error loading templates: \(error)")
            }
        }
        
        isLoading = false
    }
    
    private func createItem() async {
        guard let clientId = selectedClientId,
              let trainerId = authService.currentUser?.id else { return }
        
        do {
            if bookingType == .booking {
                _ = try await viewModel.createBooking(
                    clientId: clientId,
                    trainerId: trainerId,
                    title: title,
                    description: description.isEmpty ? nil : description,
                    startTime: startDate,
                    endTime: endDate,
                    location: location.isEmpty ? nil : location,
                    notes: notes.isEmpty ? nil : notes
                )
            } else {
                _ = try await viewModel.createPlannedSession(
                    clientId: clientId,
                    trainerId: trainerId,
                    workoutTemplateId: selectedTemplateId,
                    startTime: startDate,
                    notes: notes.isEmpty ? nil : notes
                )
            }
            
            HapticFeedback.success.generate()
            dismiss()
        } catch {
            viewModel.error = error
        }
    }
}

// MARK: - Preview

struct CreateBookingView_Previews: PreviewProvider {
    static var previews: some View {
        CreateBookingView(
            viewModel: CalendarViewModel(),
            selectedDate: Date()
        )
        .environmentObject(AuthService.shared)
    }
}

