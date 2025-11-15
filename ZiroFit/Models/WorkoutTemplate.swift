import Foundation
import WatermelonDB

final class WorkoutTemplate: Model {
    static var table: String { "workout_templates" }
    
    @field var name: String
    @field var description: String?
    @field var isPublic: Bool
    @field var createdBy: String
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var creator = belongsTo(User.self, "created_by")
    @lazy var templateExercises = children(WorkoutTemplateExercise.self, "workout_template_id")
    @lazy var workoutSessions = children(WorkoutSession.self, "workout_template_id")
    
    // MARK: - Initialization
    
    init(
        name: String,
        description: String? = nil,
        isPublic: Bool = false,
        createdBy: String,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.name = name
        self.description = description
        self.isPublic = isPublic
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        name = unsafeData["name"] as? String ?? ""
        description = unsafeData["description"] as? String
        isPublic = unsafeData["is_public"] as? Bool ?? false
        createdBy = unsafeData["created_by"] as? String ?? ""
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["name"] = name
        dict["description"] = description
        dict["is_public"] = isPublic
        dict["created_by"] = createdBy
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        name: String,
        description: String? = nil,
        isPublic: Bool = false,
        createdBy: String
    ) async throws -> WorkoutTemplate {
        let template = WorkoutTemplate(
            name: name,
            description: description,
            isPublic: isPublic,
            createdBy: createdBy
        )
        
        try await template.save()
        return template
    }
    
    func update(
        name: String? = nil,
        description: String? = nil,
        isPublic: Bool? = nil
    ) async throws -> WorkoutTemplate {
        if let name = name { self.name = name }
        if let description = description { self.description = description }
        if let isPublic = isPublic { self.isPublic = isPublic }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByName(_ name: String) async throws -> WorkoutTemplate? {
        return try await database.collections.get(table: table)
            .query(where: ["name == ?", name])
            .fetchOne()
    }
    
    static func findPublicTemplates() async throws -> [WorkoutTemplate] {
        return try await database.collections.get(table: table)
            .query(where: ["is_public == ?", true])
            .fetchAll()
    }
    
    static func findByCreator(_ userId: String) async throws -> [WorkoutTemplate] {
        return try await database.collections.get(table: table)
            .query(where: ["created_by == ?", userId])
            .fetchAll()
    }
    
    // MARK: - Relationships Helpers
    
    func getCreator() async throws -> User? {
        return try await creator.fetch()
    }
    
    func getTemplateExercises() async throws -> [WorkoutTemplateExercise] {
        return try await templateExercises.fetch()
    }
    
    func getWorkoutSessions() async throws -> [WorkoutSession] {
        return try await workoutSessions.fetch()
    }
    
    // MARK: - Template Management
    
    func addExercise(
        _ exercise: Exercise,
        orderIndex: Int = 0,
        sets: Int? = nil,
        repetitions: String? = nil,
        restSeconds: Int? = nil,
        notes: String? = nil
    ) async throws -> WorkoutTemplateExercise {
        let templateExercise = WorkoutTemplateExercise(
            workoutTemplateId: id,
            exerciseId: exercise.id,
            orderIndex: orderIndex,
            sets: sets,
            repetitions: repetitions,
            restSeconds: restSeconds,
            notes: notes
        )
        
        try await templateExercise.save()
        return templateExercise
    }
    
    func removeExercise(_ templateExercise: WorkoutTemplateExercise) async throws {
        try await templateExercise.delete()
    }
}
