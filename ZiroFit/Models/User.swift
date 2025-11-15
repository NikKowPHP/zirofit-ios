import Foundation
import WatermelonDB

final class User: Model {
    static var table: String { "users" }
    
    @field var email: String
    @field var firstName: String?
    @field var lastName: String?
    @field var role: String
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var clients = children(User.self, "trainer_id")
    @lazy var trainer = belongsTo(User.self, "trainer_id")
    @lazy var workoutSessions = children(WorkoutSession.self, "trainer_id")
    @lazy var clientSessions = children(WorkoutSession.self, "client_id")
    @lazy var createdTemplates = children(WorkoutTemplate.self, "created_by")
    
    // Computed properties
    var fullName: String {
        [firstName, lastName].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
    }
    
    var isTrainer: Bool {
        return role.uppercased() == "TRAINER"
    }
    
    // MARK: - Initialization
    
    init(
        email: String,
        firstName: String? = nil,
        lastName: String? = nil,
        role: String = "USER",
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.email = email
        self.firstName = firstName
        self.lastName = lastName
        self.role = role.uppercased()
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        email = unsafeData["email"] as? String ?? ""
        firstName = unsafeData["first_name"] as? String
        lastName = unsafeData["last_name"] as? String
        role = unsafeData["role"] as? String ?? "USER"
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["email"] = email
        dict["first_name"] = firstName
        dict["last_name"] = lastName
        dict["role"] = role
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        email: String,
        firstName: String? = nil,
        lastName: String? = nil,
        role: String = "USER"
    ) async throws -> User {
        let user = User(
            email: email,
            firstName: firstName,
            lastName: lastName,
            role: role
        )
        
        try await user.save()
        return user
    }
    
    func update(
        email: String? = nil,
        firstName: String? = nil,
        lastName: String? = nil,
        role: String? = nil
    ) async throws -> User {
        if let email = email { self.email = email }
        if let firstName = firstName { self.firstName = firstName }
        if let lastName = lastName { self.lastName = lastName }
        if let role = role { self.role = role.uppercased() }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByEmail(_ email: String) async throws -> User? {
        return try await database.collections.get(table: table)
            .query(where: ["email == ?", email])
            .fetchOne()
    }
    
    static func findAllTrainers() async throws -> [User] {
        return try await database.collections.get(table: table)
            .query(where: ["role == ?", "TRAINER"])
            .fetchAll()
    }
    
    // MARK: - Relationships Helpers
    
    func getClients() async throws -> [User] {
        guard isTrainer else { return [] }
        return try await clients.fetch()
    }
    
    func getTrainer() async throws -> User? {
        guard !isTrainer else { return nil }
        return try await trainer.fetch()
    }
    
    func getWorkoutSessions() async throws -> [WorkoutSession] {
        return try await workoutSessions.fetch()
    }
    
    func getClientSessions() async throws -> [WorkoutSession] {
        return try await clientSessions.fetch()
    }
    
    func getCreatedTemplates() async throws -> [WorkoutTemplate] {
        return try await createdTemplates.fetch()
    }
}
