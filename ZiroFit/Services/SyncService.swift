import Foundation
import WatermelonDB
import Combine
import Network

@MainActor
final class SyncService: ObservableObject {
    static let shared = SyncService()
    
    private let apiService = ApiService.shared
    private let authService = AuthService.shared
    private var syncCancellable: AnyCancellable?
    private var networkMonitor = NWPathMonitor()
    private var cancellables = Set<AnyCancellable>()
    
    @Published private(set) var isSyncing = false
    @Published private(set) var lastSyncDate: Date?
    @Published private(set) var syncError: Error?
    @Published private(set) var isOnline = true
    
    private init() {
        setupNetworkMonitoring()
        setupAutoSync()
    }
    
    // MARK: - Public Methods
    
    func sync(force: Bool = false) async {
        guard !isSyncing else { return }
        guard authService.isAuthenticated else { return }
        
        isSyncing = true
        syncError = nil
        
        do {
            try await apiService.sync()
            lastSyncDate = Date()
        } catch {
            syncError = error
            print("Sync failed: \(error.localizedDescription)")
        }
        
        isSyncing = false
    }
    
    // MARK: - Private Methods
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isOnline = path.status == .satisfied
                if self?.isOnline == true {
                    Task { await self?.sync() }
                }
            }
        }
        
        let queue = DispatchQueue(label: "com.zirofit.networkMonitor")
        networkMonitor.start(queue: queue)
    }
    
    private func setupAutoSync() {
        // Sync when app becomes active
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                Task { await self?.sync() }
            }
            .store(in: &cancellables)
        
        // Sync when network becomes available
        $isOnline
            .filter { $0 }
            .sink { [weak self] _ in
                Task { await self?.sync() }
            }
            .store(in: &cancellables)
        
        // Sync when user logs in
        authService.$isAuthenticated
            .filter { $0 }
            .sink { [weak self] _ in
                Task { await self?.sync(force: true) }
            }
            .store(in: &cancellables)
    }
}
