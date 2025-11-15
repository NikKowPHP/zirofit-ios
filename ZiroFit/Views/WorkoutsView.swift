import SwiftUI
import WatermelonDB

struct WorkoutsView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var syncService = SyncService.shared
    @State private var workoutSessions: [WorkoutSession] = []
    @State private var isLoading = false
    @State private var selectedFilter: WorkoutFilter = .all
    @State private var showingNewSession = false
    
    enum WorkoutFilter: String, CaseIterable {
        case all = "All"
        case planned = "Planned"
        case inProgress = "In Progress"
        case completed = "Completed"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter Picker
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(WorkoutFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                // Workout List
                if isLoading && workoutSessions.isEmpty {
                    ProgressView("Loading workouts...")
                } else if filteredWorkouts.isEmpty {
                    emptyStateView
                } else {
                    workoutListView
                }
            }
            .navigationTitle("Workouts")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        Button {
                            HapticFeedback.light.generate()
                            showingNewSession = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .imageScale(.large)
                        }
                        SyncIndicatorView()
                    }
                }
            }
            .refreshable {
                await loadWorkouts()
            }
            .task {
                await loadWorkouts()
            }
            .sheet(isPresented: $showingNewSession) {
                if let trainerId = authService.currentUser?.id {
                    NavigationView {
                        NewWorkoutSessionView(trainerId: trainerId) { session in
                            workoutSessions.insert(session, at: 0)
                            showingNewSession = false
                        }
                    }
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "dumbbell")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Workouts")
                .font(.title2)
                .fontWeight(.medium)
            
            Text("Workout sessions will appear here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxHeight: .infinity)
    }
    
    private var workoutListView: some View {
        List {
            ForEach(filteredWorkouts) { session in
                NavigationLink(destination: WorkoutSessionView(session: session)) {
                    WorkoutSessionRow(session: session)
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private var filteredWorkouts: [WorkoutSession] {
        switch selectedFilter {
        case .all:
            return workoutSessions
        case .planned:
            return workoutSessions.filter { $0.status.lowercased() == "planned" }
        case .inProgress:
            return workoutSessions.filter { $0.status.lowercased() == "in_progress" }
        case .completed:
            return workoutSessions.filter { $0.status.lowercased() == "completed" }
        }
    }
    
    private func loadWorkouts() async {
        guard let trainerId = authService.currentUser?.id else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            workoutSessions = try await WorkoutSession.findByTrainer(trainerId)
        } catch {
            print("Error loading workouts: \(error)")
        }
    }
}

struct WorkoutSessionRow: View {
    let session: WorkoutSession
    @State private var client: User?
    @State private var template: WorkoutTemplate?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(template?.name ?? "Workout Session")
                    .font(.headline)
                
                Spacer()
                
                StatusBadge(status: session.status)
            }
            
            if let clientName = client?.fullName {
                HStack {
                    Image(systemName: "person.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(clientName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            HStack {
                Image(systemName: "calendar")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(formatDate(session.startTime))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if let endTime = session.endTime {
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(formatDuration(start: session.startTime, end: endTime))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .task {
            client = try? await session.client.fetch()
            template = try? await session.workoutTemplate?.fetch()
        }
    }
    
    private func formatDate(_ timestamp: Double) -> String {
        let date = Date(timeIntervalSince1970: timestamp)
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func formatDuration(start: Double, end: Double) -> String {
        let duration = end - start
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}

struct StatusBadge: View {
    let status: String
    
    var body: some View {
        Text(status.uppercased())
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor.opacity(0.2))
            .foregroundColor(statusColor)
            .cornerRadius(8)
    }
    
    private var statusColor: Color {
        switch status.lowercased() {
        case "planned":
            return .blue
        case "in_progress":
            return .orange
        case "completed":
            return .green
        case "cancelled":
            return .red
        default:
            return .gray
        }
    }
}

private struct NewWorkoutSessionView: View {
    let trainerId: String
    var onCreated: (WorkoutSession) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var clients: [Client] = []
    @State private var templates: [WorkoutTemplate] = []
    @State private var selectedClientId: String?
    @State private var selectedTemplateId: String?
    @State private var startTime = Date()
    @State private var notes = ""
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    var body: some View {
        Form {
            Section(header: Text("Client")) {
                if clients.isEmpty {
                    ProgressView("Loading clients...")
                } else {
                    Picker("Select Client", selection: $selectedClientId) {
                        ForEach(clients) { client in
                            Text(client.displayName)
                                .tag(client.userId ?? client.id)
                        }
                    }
                }
            }
            
            Section(header: Text("Template")) {
                Picker("Workout Template", selection: $selectedTemplateId) {
                    Text("None").tag(String?.none)
                    ForEach(templates) { template in
                        Text(template.name).tag(String?.some(template.id))
                    }
                }
            }
            
            Section(header: Text("Details")) {
                DatePicker("Start Time", selection: $startTime)
                
                TextEditor(text: $notes)
                    .frame(minHeight: 80)
            }
        }
        .navigationTitle("New Workout")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .disabled(isSaving)
            }
            
            ToolbarItem(placement: .confirmationAction) {
                if isSaving {
                    ProgressView()
                } else {
                    Button("Create") {
                        Task { await save() }
                    }
                    .disabled(selectedClientId == nil)
                }
            }
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .task {
            await loadData()
        }
    }
    
    private func loadData() async {
        do {
            clients = try await Client.findByTrainer(trainerId)
            templates = try await WorkoutTemplate.findByCreator(trainerId)
            selectedClientId = clients.first?.userId ?? clients.first?.id
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func save() async {
        guard let clientId = selectedClientId else { return }
        isSaving = true
        defer { isSaving = false }
        
        do {
            let session = try await WorkoutSession.create(
                clientId: clientId,
                trainerId: trainerId,
                workoutTemplateId: selectedTemplateId,
                status: .planned,
                startTime: startTime.timeIntervalSince1970,
                notes: notes.isEmpty ? nil : notes
            )
            onCreated(session)
            HapticFeedback.success.generate()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct WorkoutsView_Previews: PreviewProvider {
    static var previews: some View {
        WorkoutsView()
            .environmentObject(AuthService.shared)
    }
}

