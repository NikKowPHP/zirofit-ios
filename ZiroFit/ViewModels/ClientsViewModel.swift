import Foundation
import WatermelonDB
import Combine

@MainActor
final class ClientsViewModel: ObservableObject {
    @Published private(set) var clients: [Client] = []
    @Published private(set) var isLoading = false
    @Published var error: Error?
    
    private var cancellables = Set<AnyCancellable>()
    private var authService: AuthService?
    private var database: Database?
    
    // MARK: - Setup
    
    func setup(authService: AuthService) async {
        self.authService = authService
        self.database = await Database.shared
        
        // Observe auth state changes
        authService.$isAuthenticated
            .sink { [weak self] isAuthenticated in
                if isAuthenticated {
                    Task { [weak self] in
                        await self?.loadClients()
                        await self?.setupObservation()
                    }
                } else {
                    self?.clients = []
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Data Loading
    
    private func loadClients() async {
        guard let currentUser = authService?.currentUser else { return }
        
        do {
            isLoading = true
            clients = try await Client.findByTrainer(currentUser.id)
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    private func setupObservation() async {
        guard let database = database else { return }
        
        // Observe changes to the clients table
        do {
            let collection = try database.collections.get(table: Client.table)
            
            // Initial query
            let query = collection.query(where: ["trainer_id == ?", authService?.currentUser?.id ?? ""])
                .orderBy("created_at", isDescending: true)
            
            // Set up observation
            try query.observe()
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            print("Observation error: \(error)")
                        }
                    },
                    receiveValue: { [weak self] clients in
                        self?.clients = clients
                    }
                )
                .store(in: &cancellables)
        } catch {
            self.error = error
        }
    }
    
    // MARK: - Actions
    
    func refresh() async {
        // First try to sync with the server
        await SyncService.shared.sync()
        
        // Then refresh the local data
        await loadClients()
    }
    
    func deleteClient(_ client: Client) async {
        do {
            // Mark as deleted locally
            try await client.update(status: "deleted")
            
            // Remove from the local array immediately for better UX
            if let index = clients.firstIndex(where: { $0.id == client.id }) {
                clients.remove(at: index)
            }
            
            // Sync with the server
            await SyncService.shared.sync()
        } catch {
            self.error = error
        }
    }
    
    // MARK: - Helpers
    
    func clientStatusText(_ client: Client) -> String {
        switch client.status.lowercased() {
        case "active":
            return "Active"
        case "paused":
            return "Paused"
        case "inactive":
            return "Inactive"
        default:
            return client.status.capitalized
        }
    }
    
    func clientStatusColor(_ client: Client) -> Color {
        switch client.status.lowercased() {
        case "active":
            return .green
        case "paused":
            return .orange
        case "inactive":
            return .gray
        default:
            return .secondary
        }
    }
}

// MARK: - Preview Helpers

extension ClientsViewModel {
    static func previewWithClients(_ clients: [Client] = []) -> ClientsViewModel {
        let viewModel = ClientsViewModel()
        viewModel.clients = clients
        return viewModel
    }
}
