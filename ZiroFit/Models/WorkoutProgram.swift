import Foundation
import WatermelonDB

final class WorkoutProgram: Model, Identifiable {
    static var table: String { "workout_programs" }
    
    @field var name: String
    @field var description: String?
    @field var trainerId: String?
    @field var category: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    @field var deletedAt: Double?
    
    @lazy var trainer = belongsTo(User.self, "trainer_id")
    @lazy var templates = children(WorkoutTemplate.self, "program_id")
    
    init(
        name: String,
        description: String? = nil,
        trainerId: String? = nil,
        category: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970,
        deletedAt: Double? = nil
    ) {
        self.name = name
        self.description = description
        self.trainerId = trainerId
        self.category = category
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
    
    required init(unsafeData: [String : Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        name = unsafeData["name"] as? String ?? ""
        description = unsafeData["description"] as? String
        trainerId = unsafeData["trainer_id"] as? String
        category = unsafeData["category"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
        deletedAt = unsafeData["deleted_at"] as? Double
    }
    
    override func encode() -> [String : Any] {
        var dict = super.encode()
        dict["name"] = name
        dict["description"] = description
        dict["trainer_id"] = trainerId
        dict["category"] = category
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        dict["deleted_at"] = deletedAt
        return dict
    }
    
    @discardableResult
    static func create(
        name: String,
        description: String? = nil,
        trainerId: String? = nil,
        category: String? = nil
    ) async throws -> WorkoutProgram {
        let program = WorkoutProgram(
            name: name,
            description: description,
            trainerId: trainerId,
            category: category
        )
        
        try await program.save()
        return program
    }
    
    func update(
        name: String? = nil,
        description: String? = nil,
        category: String? = nil
    ) async throws -> WorkoutProgram {
        if let name = name { self.name = name }
        if let description = description { self.description = description }
        if let category = category { self.category = category }
        
        updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    static func findByTrainer(_ trainerId: String) async throws -> [WorkoutProgram] {
        try await database.collections.get(table: table)
            .query(where: ["trainer_id == ?", trainerId])
            .orderBy("created_at", isDescending: true)
            .fetchAll()
    }
}

