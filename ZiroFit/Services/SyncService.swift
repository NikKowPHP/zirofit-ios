import Foundation
import WatermelonDB
import Combine
import Network
import Supabase

// Sync response structures
struct SyncPullResponse: Codable {
    let changes: SyncChanges
    let timestamp: Double
}

struct SyncChanges: Codable {
    let created: [String: [[String: AnyCodable]]]
    let updated: [String: [[String: AnyCodable]]]
    let deleted: [String: [String]]
}

struct SyncPushRequest: Codable {
    let changes: SyncChanges
}

// Helper for encoding/decoding Any values
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode AnyCodable")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: container.codingPath, debugDescription: "Cannot encode value"))
        }
    }
}

// Sync Error Types
enum SyncError: Error, LocalizedError {
    case offline
    case unauthorized
    case invalidURL
    case invalidResponse
    case serverError(String)
    case unifiedEndpointNotAvailable
    case encodingError
    
    var errorDescription: String? {
        switch self {
        case .offline:
            return "You are currently offline. Changes will be synced when you're back online."
        case .unauthorized:
            return "You are not authorized to perform this action"
        case .invalidURL:
            return "Invalid URL for sync endpoint"
        case .invalidResponse:
            return "Invalid response from server"
        case .serverError(let message):
            return "Server error: \(message)"
        case .unifiedEndpointNotAvailable:
            return "Unified sync endpoints are not available. Please configure BACKEND_API_URL in Info.plist"
        case .encodingError:
            return "Failed to encode sync data"
        }
    }
}

// Pending Operation structure (matching ApiService)
private struct PendingOperation: Codable {
    let id: String
    let type: String
    let entity: String
    let data: [String: Any]
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, type, entity, data, createdAt
    }
    
    init(type: String, entity: String, data: [String: Any]) {
        self.id = UUID().uuidString
        self.type = type
        self.entity = entity
        self.data = data
        self.createdAt = Date()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(entity, forKey: .entity)
        let payload = try JSONSerialization.data(withJSONObject: data)
        let payloadString = String(data: payload, encoding: .utf8)
        try container.encode(payloadString, forKey: .data)
        try container.encode(createdAt, forKey: .createdAt)
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        entity = try container.decode(String.self, forKey: .entity)
        let dataString = try container.decode(String.self, forKey: .data)
        if let payload = dataString.data(using: .utf8),
           let dict = try JSONSerialization.jsonObject(with: payload) as? [String: Any] {
            data = dict
        } else {
            data = [:]
        }
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}

@MainActor
final class SyncService: ObservableObject {
    static let shared = SyncService()
    
    private let authService = AuthService.shared
    private var syncCancellable: AnyCancellable?
    private var networkMonitor = NWPathMonitor()
    private var cancellables = Set<AnyCancellable>()
    
    private let lastPulledAtKey = "last_pulled_at"
    private let lastPushedAtKey = "last_pushed_at"
    
    @Published private(set) var isSyncing = false
    @Published private(set) var lastSyncDate: Date?
    @Published private(set) var pendingOperationCount: Int = 0
    @Published private(set) var syncError: Error?
    @Published private(set) var isOnline = true
    
    private init() {
        setupNetworkMonitoring()
        setupAutoSync()
        Task { await refreshPendingOperationCount() }
    }
    
    // MARK: - Public Methods
    
    func sync(force: Bool = false) async {
        guard !isSyncing else { return }
        guard authService.isAuthenticated else { return }
        guard isOnline else { return }
        
        isSyncing = true
        syncError = nil
        
        do {
            // First push local changes, then pull remote changes
            try await push()
            try await pull(force: force)
            lastSyncDate = Date()
        } catch {
            syncError = error
            print("Sync failed: \(error.localizedDescription)")
        }
        
        isSyncing = false
    }
    
    // MARK: - Pull Method
    
    func pull(force: Bool = false) async throws {
        guard isOnline else {
            throw SyncError.offline
        }
        
        // Get last pulled timestamp
        let lastPulledAt: Double = force ? 0 : UserDefaults.standard.double(forKey: lastPulledAtKey)
        
        // Build URL for sync pull endpoint
        let baseURL = AppConfig.backendApiUrl
        let urlString: String
        if baseURL.contains("/api") {
            urlString = "\(baseURL)/sync/pull"
        } else {
            // If using Supabase directly, we'll need to use a different approach
            // For now, fall back to per-model sync via ApiService
            throw SyncError.unifiedEndpointNotAvailable
        }
        
        guard let url = URL(string: urlString) else {
            throw SyncError.invalidURL
        }
        
        // Get auth token from Supabase
        let supabaseClient = SupabaseClient(
            supabaseURL: URL(string: AppConfig.supabaseUrl)!,
            supabaseKey: AppConfig.supabaseAnonKey
        )
        guard let session = try? await supabaseClient.auth.session else {
            throw SyncError.unauthorized
        }
        
        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add last_pulled_at as query parameter
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "last_pulled_at", value: String(lastPulledAt))]
        if let finalURL = components?.url {
            request.url = finalURL
        }
        
        // Perform request
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SyncError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == 401 {
                throw SyncError.unauthorized
            }
            throw SyncError.serverError("Server returned status code \(httpResponse.statusCode)")
        }
        
        // Decode response
        let decoder = JSONDecoder()
        let syncResponse = try decoder.decode(SyncPullResponse.self, from: data)
        
        // Process changes in a batch
        try await processPullChanges(syncResponse.changes)
        
        // Save new timestamp
        UserDefaults.standard.set(syncResponse.timestamp, forKey: lastPulledAtKey)
    }
    
    // MARK: - Push Method
    
    func push() async throws {
        guard isOnline else {
            throw SyncError.offline
        }
        
        // Gather all local changes
        let changes = try await gatherLocalChanges()
        
        // If no changes, skip push
        let hasChanges = !changes.created.isEmpty || !changes.updated.isEmpty || !changes.deleted.isEmpty
        guard hasChanges else { return }
        
        // Build URL for sync push endpoint
        let baseURL = AppConfig.backendApiUrl
        let urlString: String
        if baseURL.contains("/api") {
            urlString = "\(baseURL)/sync/push"
        } else {
            throw SyncError.unifiedEndpointNotAvailable
        }
        
        guard let url = URL(string: urlString) else {
            throw SyncError.invalidURL
        }
        
        // Get auth token from Supabase
        let supabaseClient = SupabaseClient(
            supabaseURL: URL(string: AppConfig.supabaseUrl)!,
            supabaseKey: AppConfig.supabaseAnonKey
        )
        guard let session = try? await supabaseClient.auth.session else {
            throw SyncError.unauthorized
        }
        
        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Encode request body
        let pushRequest = SyncPushRequest(changes: changes)
        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(pushRequest)
        
        // Perform request
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SyncError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == 401 {
                throw SyncError.unauthorized
            }
            throw SyncError.serverError("Server returned status code \(httpResponse.statusCode)")
        }
        
        // Clear change queue on success
        try await clearChangeQueue()
        
        // Update last pushed timestamp
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastPushedAtKey)
    }
    
    // MARK: - Private Helper Methods
    
    private func processPullChanges(_ changes: SyncChanges) async throws {
        // Process created records
        for (table, records) in changes.created {
            for recordDict in records {
                let record = recordDict.mapValues { $0.value }
                try await insertOrUpdateRecord(record, into: table)
            }
        }
        
        // Process updated records
        for (table, records) in changes.updated {
            for recordDict in records {
                let record = recordDict.mapValues { $0.value }
                try await insertOrUpdateRecord(record, into: table)
            }
        }
        
        // Process deleted records
        for (table, ids) in changes.deleted {
            for id in ids {
                try await database.write { db in
                    try db.execute(sql: "DELETE FROM \(table) WHERE id = ?", arguments: [id])
                }
            }
        }
    }
    
    private func insertOrUpdateRecord(_ record: [String: Any], into table: String) async throws {
        try await database.write { db in
            try db.insertOrUpdate(record, into: table)
        }
    }
    
    private func gatherLocalChanges() async throws -> SyncChanges {
        // Gather changes from pending_operations table
        // This is a simplified approach - in production, you might want to track
        // changes more granularly using timestamps
        
        var created: [String: [[String: AnyCodable]]] = [:]
        var updated: [String: [[String: AnyCodable]]] = [:]
        var deleted: [String: [String]] = [:]
        
        // Get all pending operations
        let allOps: [PendingOperation] = try await database.collections.get(table: "pending_operations")
            .query()
            .orderBy("createdAt")
            .fetchAll()
        
        // Group operations by type and entity
        for op in allOps {
            switch op.type {
            case "CREATE":
                if created[op.entity] == nil {
                    created[op.entity] = []
                }
                created[op.entity]?.append(op.data.mapValues { AnyCodable($0) })
                
            case "UPDATE":
                if updated[op.entity] == nil {
                    updated[op.entity] = []
                }
                updated[op.entity]?.append(op.data.mapValues { AnyCodable($0) })
                
            case "DELETE":
                if let id = op.data["id"] as? String {
                    if deleted[op.entity] == nil {
                        deleted[op.entity] = []
                    }
                    deleted[op.entity]?.append(id)
                }
                
            default:
                break
            }
        }
        
        return SyncChanges(created: created, updated: updated, deleted: deleted)
    }
    
    private func clearChangeQueue() async throws {
        // Clear all pending operations after successful sync
        // In production, you might want to track which specific operations succeeded
        try await database.write { db in
            try db.execute(sql: "DELETE FROM pending_operations")
        }
        await refreshPendingOperationCount()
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
    
    func refreshPendingOperationCount() async {
        do {
            let pending = try await database.collections.get(table: "pending_operations")
                .query()
                .fetchAll()
            await MainActor.run {
                self.pendingOperationCount = pending.count
            }
        } catch {
            print("Failed to count pending operations: \(error)")
        }
    }
}
