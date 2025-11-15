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
    
    // MARK: - Workout Sessions
    
    func fetchWorkoutSessions() async throws -> [WorkoutSession] {
        guard let userId = authService.currentUser?.id else {
            throw ApiError.unauthorized
        }
        
        // First try to get from local database
        let localSessions: [WorkoutSession] = try await database.collections.get(table: "workout_sessions")
            .query(where: ["client_id == ? OR trainer_id == ?", userId, userId])
            .orderBy("start_time", isDescending: true)
            .fetchAll()
        
        // If online, try to sync with remote
        if networkMonitor.isConnected {
            do {
                let remoteSessions: [WorkoutSession] = try await client.database
                    .from("workout_sessions")
                    .select()
                    .or("client_id.eq.\(userId),trainer_id.eq.\(userId)")
                    .order("start_time", ascending: false)
                    .execute()
                    .value
                
                // Update local database
                try await database.write { db in
                    for session in remoteSessions {
                        try db.insertOrUpdate(session, into: "workout_sessions")
                    }
                }
                
                return remoteSessions
            } catch {
                // If we can't fetch from remote but have local data, return that
                if !localSessions.isEmpty {
                    return localSessions
                }
                throw mapError(error)
            }
        }
        
        return localSessions
    }
    
    func createWorkoutSession(_ session: WorkoutSession) async throws -> WorkoutSession {
        // First save locally
        try await session.save()
        
        // If online, try to sync with remote
        if networkMonitor.isConnected {
            do {
                let createdSession: WorkoutSession = try await client.database
                    .from("workout_sessions")
                    .insert(session.toDictionary())
                    .select()
                    .single()
                    .execute()
                    .value
                
                // Update local database with server-generated fields
                try await database.write { db in
                    try db.insertOrUpdate(createdSession, into: "workout_sessions")
                }
                
                return createdSession
            } catch {
                // If we're offline, queue the operation for later sync
                try await queueOperation(.create, entity: "workout_sessions", data: session.toDictionary())
                return session
            }
        } else {
            // Queue for sync when back online
            try await queueOperation(.create, entity: "workout_sessions", data: session.toDictionary())
            return session
        }
    }
    
    // MARK: - Exercises
    
    func fetchExercises() async throws -> [Exercise] {
        // First try to get from local database
        let localExercises: [Exercise] = try await database.collections.get(table: "exercises")
            .query()
            .orderBy("name")
            .fetchAll()
        
        // If online, try to sync with remote
        if networkMonitor.isConnected {
            do {
                let remoteExercises: [Exercise] = try await client.database
                    .from("exercises")
                    .select()
                    .order("name")
                    .execute()
                    .value
                
                // Update local database
                try await database.write { db in
                    for exercise in remoteExercises {
                        try db.insertOrUpdate(exercise, into: "exercises")
                    }
                }
                
                return remoteExercises
            } catch {
                // If we can't fetch from remote but have local data, return that
                if !localExercises.isEmpty {
                    return localExercises
                }
                throw mapError(error)
            }
        }
        
        return localExercises
    }
    
    // MARK: - Sync
    
    func sync() async throws {
        guard networkMonitor.isConnected else {
            throw ApiError.offline
        }
        
        // Process pending operations
        try await processPendingOperations()
        
        // Perform full sync of all entities
        try await withThrowingTaskGroup(of: Void.self) { group in
            // Sync exercises first as they're referenced by other entities
            group.addTask { try await self.fetchExercises() }
            
            // Then sync other entities in parallel
            if let userId = self.authService.currentUser?.id {
                group.addTask { _ = try await self.fetchWorkoutSessions() }
                // Add more sync tasks as needed
            }
            
            try await group.waitForAll()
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
            try container.encode(JSONSerialization.data(withJSONObject: data), forKey: .data)
            try container.encode(createdAt, forKey: .createdAt)
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(String.self, forKey: .id)
            type = try container.decode(OperationType.self, forKey: .type)
            entity = try container.decode(String.self, forKey: .entity)
            let dataData = try container.decode(Data.self, forKey: .data)
            data = try JSONSerialization.jsonObject(with: dataData) as? [String: Any] ?? [:]
            createdAt = try container.decode(Date.self, forKey: .createdAt)
        }
    }
    
    private func queueOperation(_ type: OperationType, entity: String, data: [String: Any]) async throws {
        let operation = PendingOperation(type: type, entity: entity, data: data)
        
        try await database.write { db in
            try db.insert(operation, into: "pending_operations")
        }
    }
    
    private func processPendingOperations() async throws {
        let operations: [PendingOperation] = try await database.collections.get(table: "pending_operations")
            .query()
            .orderBy("createdAt")
            .fetchAll()
        
        for operation in operations {
            do {
                switch operation.type {
                case .create:
                    _ = try await client.database
                        .from(operation.entity)
                        .insert(operation.data)
                        .execute()
                    
                case .update:
                    if let id = operation.data["id"] as? String {
                        _ = try await client.database
                            .from(operation.entity)
                            .update(operation.data)
                            .eq("id", value: id)
                            .execute()
                    }
                    
                case .delete:
                    if let id = operation.data["id"] as? String {
                        _ = try await client.database
                            .from(operation.entity)
                            .delete()
                            .eq("id", value: id)
                            .execute()
                    }
                }
                
                // Remove the operation if successful
                try await database.write { db in
                    try db.execute(sql: "DELETE FROM pending_operations WHERE id = ?", arguments: [operation.id])
                }
                
            } catch {
                // If we get a 4xx error, the operation is invalid and should be removed
                if let error = error as? URLError, (400...499).contains(error.errorCode) {
                    try await database.write { db in
                        try db.execute(sql: "DELETE FROM pending_operations WHERE id = ?", arguments: [operation.id])
                    }
                }
                // For other errors, keep the operation and try again later
                throw error
            }
        }
    }
    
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
