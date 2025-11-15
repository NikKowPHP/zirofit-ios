import Foundation
import WatermelonDB
import Combine

@MainActor
final class ClientDetailViewModel: ObservableObject {
    @Published var client: Client
    @Published var user: User?
    @Published var workoutSessions: [WorkoutSession] = []
    @Published var isLoading = false
    @Published var error: Error?
    @Published var isEditing = false
    @Published var showDeleteConfirmation = false
    
    // Form fields
    @Published var notes: String
    @Published var status: String
    
    private var cancellables = Set<AnyCancellable>()
    private var observationToken: AnyCancellable?
    
    init(client: Client) {
        self.client = client
        self.notes = client.notes ?? ""
        self.status = client.status
        
        // Set up observation for client changes
        observeClient()
    }
    
    private func observeClient() {
        observationToken = client.observe()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.error = error
                    }
                },
                receiveValue: { [weak self] client in
                    self?.client = client
                    self?.notes = client.notes ?? ""
                    self?.status = client.status
                }
            )
    }
    
    func loadData() async {
        isLoading = true
        
        do {
            // Load user data
            user = try await client.user.fetch()
            
            // Load workout sessions
            workoutSessions = try await client.workoutSessions.fetch()
                .sorted { $0.startTime > $1.startTime }
            
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    func saveChanges() async -> Bool {
        do {
            try await client.update(notes: notes.isEmpty ? nil : notes, status: status)
            await SyncService.shared.sync()
            return true
        } catch {
            self.error = error
            return false
        }
    }
    
    func deleteClient() async -> Bool {
        do {
            try await client.update(status: "deleted")
            await SyncService.shared.sync()
            return true
        } catch {
            self.error = error
            return false
        }
    }
    
    // MARK: - Helpers
    
    var statusOptions: [String] {
        ["active", "paused", "inactive"]
    }
    
    var statusDisplayName: String {
        switch client.status.lowercased() {
        case "active": return "Active"
        case "paused": return "Paused"
        case "inactive": return "Inactive"
        default: return client.status.capitalized
        }
    }
    
    var statusColor: Color {
        switch client.status.lowercased() {
        case "active": return .green
        case "paused": return .orange
        case "inactive": return .gray
        default: return .secondary
        }
    }
    
    var lastWorkoutDate: String? {
        guard let latestWorkout = workoutSessions.first else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: latestWorkout.startTime, relativeTo: Date())
    }
    
    var workoutCount: Int {
        workoutSessions.count
    }
}
