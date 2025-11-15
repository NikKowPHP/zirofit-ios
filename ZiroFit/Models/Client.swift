import Foundation
import WatermelonDB

final class Client: Model {
    static var table: String { "clients" }
    
    @field var userId: String?
    @field var trainerId: String
    @field var name: String
    @field var email: String?
    @field var phone: String?
    @field var dateOfBirth: Double?
    @field var goals: String?
    @field var healthNotes: String?
    @field var emergencyContactName: String?
    @field var emergencyContactPhone: String?
    @field var status: String
    @field var notes: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    @field var deletedAt: Double?
    
    // Relationships
    @lazy var user = belongsTo(User.self, "user_id")
    @lazy var trainer = belongsTo(User.self, "trainer_id")
    @lazy var workoutSessions = children(WorkoutSession.self, "client_id")
    @lazy var measurements = children(ClientMeasurement.self, "client_id")
    @lazy var progressPhotos = children(ClientProgressPhoto.self, "client_id")
    
    // MARK: - Initialization
    
    init(
        userId: String?,
        trainerId: String,
        name: String,
        email: String? = nil,
        phone: String? = nil,
        dateOfBirth: Date? = nil,
        goals: String? = nil,
        healthNotes: String? = nil,
        emergencyContactName: String? = nil,
        emergencyContactPhone: String? = nil,
        status: String = "ACTIVE",
        notes: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970,
        deletedAt: Double? = nil
    ) {
        self.userId = userId
        self.trainerId = trainerId
        self.name = name
        self.email = email
        self.phone = phone
        self.dateOfBirth = dateOfBirth?.timeIntervalSince1970
        self.goals = goals
        self.healthNotes = healthNotes
        self.emergencyContactName = emergencyContactName
        self.emergencyContactPhone = emergencyContactPhone
        self.status = status
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        userId = unsafeData["user_id"] as? String
        trainerId = unsafeData["trainer_id"] as? String ?? ""
        name = unsafeData["name"] as? String ?? ""
        email = unsafeData["email"] as? String
        phone = unsafeData["phone"] as? String
        if let dob = unsafeData["date_of_birth"] as? Double {
            dateOfBirth = dob
        } else {
            dateOfBirth = nil
        }
        goals = unsafeData["goals"] as? String
        healthNotes = unsafeData["health_notes"] as? String
        emergencyContactName = unsafeData["emergency_contact_name"] as? String
        emergencyContactPhone = unsafeData["emergency_contact_phone"] as? String
        status = unsafeData["status"] as? String ?? "ACTIVE"
        notes = unsafeData["notes"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
        deletedAt = unsafeData["deleted_at"] as? Double
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["user_id"] = userId
        dict["trainer_id"] = trainerId
        dict["name"] = name
        dict["email"] = email
        dict["phone"] = phone
        dict["date_of_birth"] = dateOfBirth
        dict["goals"] = goals
        dict["health_notes"] = healthNotes
        dict["emergency_contact_name"] = emergencyContactName
        dict["emergency_contact_phone"] = emergencyContactPhone
        dict["status"] = status
        dict["notes"] = notes
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        dict["deleted_at"] = deletedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        userId: String?,
        trainerId: String,
        name: String,
        email: String? = nil,
        phone: String? = nil,
        dateOfBirth: Date? = nil,
        status: String = "ACTIVE",
        notes: String? = nil
    ) async throws -> Client {
        let client = Client(
            userId: userId,
            trainerId: trainerId,
            name: name,
            email: email,
            phone: phone,
            dateOfBirth: dateOfBirth,
            status: status,
            notes: notes
        )
        
        try await client.save()
        return client
    }
    
    func update(
        name: String? = nil,
        email: String? = nil,
        phone: String? = nil,
        dateOfBirth: Date? = nil,
        goals: String? = nil,
        healthNotes: String? = nil,
        emergencyContactName: String? = nil,
        emergencyContactPhone: String? = nil,
        status: String? = nil,
        notes: String? = nil
    ) async throws -> Client {
        if let name = name { self.name = name }
        if let email = email { self.email = email }
        if let phone = phone { self.phone = phone }
        if let dateOfBirth = dateOfBirth { self.dateOfBirth = dateOfBirth.timeIntervalSince1970 }
        if let goals = goals { self.goals = goals }
        if let healthNotes = healthNotes { self.healthNotes = healthNotes }
        if let emergencyContactName = emergencyContactName { self.emergencyContactName = emergencyContactName }
        if let emergencyContactPhone = emergencyContactPhone { self.emergencyContactPhone = emergencyContactPhone }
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
        return status.lowercased() == "active" || status.uppercased() == "ACTIVE"
    }
    
    var displayName: String {
        if !name.isEmpty { return name }
        if let email = email, !email.isEmpty { return email }
        return "Client"
    }
}
