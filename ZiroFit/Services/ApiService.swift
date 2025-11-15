import Foundation
import Supabase
import WatermelonDB
import Combine

enum ApiError: Error, LocalizedError {
    case networkError(Error)
    case serverError(String)
    case unauthorized
    case notFound
    case conflict
    case validationError([String: String])
    case unknownError
    case offline
    case syncError
    
    var errorDescription: String? {
        switch self {
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .serverError(let message):
            return "Server error: \(message)"
        case .unauthorized:
            return "You are not authorized to perform this action"
        case .notFound:
            return "The requested resource was not found"
        case .conflict:
            return "A conflict occurred with the current state of the resource"
        case .validationError(let errors):
            return "Validation failed: \(errors.map { "\($0.key): \($0.value)" }.joined(separator: ", "))"
        case .offline:
            return "You are currently offline. Changes will be synced when you're back online."
        case .syncError:
            return "Failed to sync data with the server"
        case .unknownError:
            return "An unknown error occurred"
        }
    }
}

@MainActor
final class ApiService {
    static let shared = ApiService()
    
    private let client: SupabaseClient
    private let authService = AuthService.shared
    private var networkMonitor = NetworkMonitor()
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        self.client = SupabaseClient(
            supabaseURL: URL(string: AppConfig.supabaseUrl)!,
            supabaseKey: AppConfig.supabaseAnonKey
        )
        
        // Observe network status changes
        networkMonitor.startMonitoring()
    }
    
    // MARK: - Public Methods
    
    // MARK: - Workout Sessions (CRUD only - sync handled by SyncService)
    
    func fetchWorkoutSessions() async throws -> [WorkoutSession] {
        guard let userId = authService.currentUser?.id else {
            throw ApiError.unauthorized
        }
        
        // Always return from local database (sync is handled by SyncService)
        return try await database.collections.get(table: "workout_sessions")
            .query(where: ["client_id == ? OR trainer_id == ?", userId, userId])
            .orderBy("start_time", isDescending: true)
            .fetchAll()
    }
    
    func createWorkoutSession(_ session: WorkoutSession) async throws -> WorkoutSession {
        // Save locally first (offline-first)
        try await session.save()
        
        // Queue operation for sync
        try await queueOperation(.create, entity: "workout_sessions", data: session.encode())
        
        // Trigger sync if online
        if networkMonitor.isConnected {
            Task {
                await SyncService.shared.sync()
            }
        }
        
        return session
    }
    
    func updateWorkoutSession(_ session: WorkoutSession) async throws -> WorkoutSession {
        // Update locally first
        try await session.save()
        
        // Queue operation for sync
        try await queueOperation(.update, entity: "workout_sessions", data: session.encode())
        
        // Trigger sync if online
        if networkMonitor.isConnected {
            Task {
                await SyncService.shared.sync()
            }
        }
        
        return session
    }
    
    func deleteWorkoutSession(_ session: WorkoutSession) async throws {
        // Delete locally first
        try await session.delete()
        
        // Queue operation for sync
        try await queueOperation(.delete, entity: "workout_sessions", data: ["id": session.id])
        
        // Trigger sync if online
        if networkMonitor.isConnected {
            Task {
                await SyncService.shared.sync()
            }
        }
    }
    
    // MARK: - Exercises (CRUD only - sync handled by SyncService)
    
    func fetchExercises() async throws -> [Exercise] {
        // Always return from local database (sync is handled by SyncService)
        return try await database.collections.get(table: "exercises")
            .query()
            .orderBy("name")
            .fetchAll()
    }
    
    func createExercise(_ exercise: Exercise) async throws -> Exercise {
        // Save locally first
        try await exercise.save()
        
        // Queue operation for sync
        try await queueOperation(.create, entity: "exercises", data: exercise.encode())
        
        // Trigger sync if online
        if networkMonitor.isConnected {
            Task {
                await SyncService.shared.sync()
            }
        }
        
        return exercise
    }
    
    func updateExercise(_ exercise: Exercise) async throws -> Exercise {
        // Update locally first
        try await exercise.save()
        
        // Queue operation for sync
        try await queueOperation(.update, entity: "exercises", data: exercise.encode())
        
        // Trigger sync if online
        if networkMonitor.isConnected {
            Task {
                await SyncService.shared.sync()
            }
        }
        
        return exercise
    }
    
    func deleteExercise(_ exercise: Exercise) async throws {
        // Delete locally first
        try await exercise.delete()
        
        // Queue operation for sync
        try await queueOperation(.delete, entity: "exercises", data: ["id": exercise.id])
        
        // Trigger sync if online
        if networkMonitor.isConnected {
            Task {
                await SyncService.shared.sync()
            }
        }
    }
    
    // MARK: - Private Methods
    
    private enum OperationType: String, Codable {
        case create = "CREATE"
        case update = "UPDATE"
        case delete = "DELETE"
    }
    
    private struct PendingOperation: Codable {
        let id: String
        let type: OperationType
        let entity: String
        let data: [String: Any]
        let createdAt: Date
        
        enum CodingKeys: String, CodingKey {
            case id, type, entity, data, createdAt
        }
        
        init(type: OperationType, entity: String, data: [String: Any]) {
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
            type = try container.decode(OperationType.self, forKey: .type)
            entity = try container.decode(String.self, forKey: .entity)
            let dataString = try container.decode(String.self, forKey: .data)
            if let dataPayload = dataString.data(using: .utf8),
               let dict = try JSONSerialization.jsonObject(with: dataPayload) as? [String: Any] {
                data = dict
            } else {
                data = [:]
            }
            createdAt = try container.decode(Date.self, forKey: .createdAt)
        }
    }
    
    private func queueOperation(_ type: OperationType, entity: String, data: [String: Any]) async throws {
        let operation = PendingOperation(type: type, entity: entity, data: data)
        
        try await database.write { db in
            try db.insert(operation, into: "pending_operations")
        }
        
        await SyncService.shared.refreshPendingOperationCount()
    }
    
    // Note: processPendingOperations removed - sync is now handled by SyncService
    
    private func mapError(_ error: Error) -> ApiError {
        let nsError = error as NSError
        
        // Map network errors
        let nsErrorCodes = [NSURLErrorNotConnectedToInternet, NSURLErrorTimedOut, NSURLErrorNetworkConnectionLost]
        if nsError.domain == NSURLErrorDomain, nsErrorCodes.contains(nsError.code) {
            return .offline
        }
        
        // Map Supabase errors
        if let supabaseError = error as? SupabaseError {
            switch supabaseError.code {
            case 401:
                return .unauthorized
            case 404:
                return .notFound
            case 409:
                return .conflict
            case 422:
                if let details = supabaseError.details as? [String: String] {
                    return .validationError(details)
                }
                return .validationError(["general": "Validation failed"])
            case 500...599:
                return .serverError(supabaseError.message)
            default:
                return .unknownError
            }
        }
        
        return .unknownError
    }
}

// MARK: - Network Monitor

private class NetworkMonitor: ObservableObject {
    @Published private(set) var isConnected = true
    private let monitor = NWPathMonitor()
    
    init() {}
    
    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isConnected = path.status == .satisfied
            }
        }
        
        let queue = DispatchQueue(label: "NetworkMonitor")
        monitor.start(queue: queue)
    }
    
    deinit {
        monitor.cancel()
    }
}

