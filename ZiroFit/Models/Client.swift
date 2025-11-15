import Foundation
import WatermelonDB

final class Client: Model {
    static var table: String { "clients" }
    
    @field var userId: String
    @field var trainerId: String
    @field var status: String
    @field var notes: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var user = belongsTo(User.self, "user_id")
    @lazy var trainer = belongsTo(User.self, "trainer_id")
    @lazy var workoutSessions = children(WorkoutSession.self, "client_id")
    
    // MARK: - Initialization
    
    init(
        userId: String,
        trainerId: String,
        status: String = "active",
        notes: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.userId = userId
        self.trainerId = trainerId
        self.status = status
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        userId = unsafeData["user_id"] as? String ?? ""
        trainerId = unsafeData["trainer_id"] as? String ?? ""
        status = unsafeData["status"] as? String ?? "active"
        notes = unsafeData["notes"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["user_id"] = userId
        dict["trainer_id"] = trainerId
        dict["status"] = status
        dict["notes"] = notes
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        userId: String,
        trainerId: String,
        status: String = "active",
        notes: String? = nil
    ) async throws -> Client {
        let client = Client(
            userId: userId,
            trainerId: trainerId,
            status: status,
            notes: notes
        )
        
        try await client.save()
        return client
    }
    
    func update(
        status: String? = nil,
        notes: String? = nil
    ) async throws -> Client {
        if let status = status { self.status = status }
        if let notes = notes { self.notes = notes }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByTrainer(_ trainerId: String) async throws -> [Client] {
        return try await database.collections.get(table: table)
            .query(where: ["trainer_id == ?", trainerId])
            .orderBy("created_at", isDescending: true)
            .fetchAll()
    }
    
    static func findByUser(_ userId: String) async throws -> Client? {
        return try await database.collections.get(table: table)
            .query(where: ["user_id == ?", userId])
            .fetchOne()
    }
    
    // MARK: - Relationships Helpers
    
    func getUser() async throws -> User? {
        return try await user.fetch()
    }
    
    func getTrainer() async throws -> User? {
        return try await trainer.fetch()
    }
    
    func getWorkoutSessions() async throws -> [WorkoutSession] {
        return try await workoutSessions.fetch()
    }
    
    // MARK: - Computed Properties
    
    var isActive: Bool {
        return status.lowercased() == "active"
    }
}
