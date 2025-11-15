import Foundation
import WatermelonDB

enum WorkoutSessionStatus: String, Codable {
    case planned = "PLANNED"
    case inProgress = "IN_PROGRESS"
    case completed = "COMPLETED"
    case cancelled = "CANCELLED"
}

final class WorkoutSession: Model {
    static var table: String { "workout_sessions" }
    
    @field var clientId: String
    @field var trainerId: String
    @field var workoutTemplateId: String?
    @field var status: String
    @field var startTime: Double
    @field var endTime: Double?
    @field var notes: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var client = belongsTo(User.self, "client_id")
    @lazy var trainer = belongsTo(User.self, "trainer_id")
    @lazy var workoutTemplate = belongsTo(WorkoutTemplate.self, "workout_template_id")
    @lazy var exerciseLogs = children(ClientExerciseLog.self, "workout_session_id")
    
    // Computed properties
    var sessionStatus: WorkoutSessionStatus {
        get { return WorkoutSessionStatus(rawValue: status) ?? .planned }
        set { status = newValue.rawValue }
    }
    
    var duration: TimeInterval? {
        guard let endTime = endTime else { return nil }
        return endTime - startTime
    }
    
    var startDate: Date {
        get { Date(timeIntervalSince1970: startTime) }
        set { startTime = newValue.timeIntervalSince1970 }
    }
    
    var endDate: Date? {
        get {
            guard let endTime = endTime else { return nil }
            return Date(timeIntervalSince1970: endTime)
        }
        set {
            endTime = newValue?.timeIntervalSince1970
        }
    }
    
    // MARK: - Initialization
    
    init(
        clientId: String,
        trainerId: String,
        workoutTemplateId: String? = nil,
        status: WorkoutSessionStatus = .planned,
        startTime: Double = Date().timeIntervalSince1970,
        endTime: Double? = nil,
        notes: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.clientId = clientId
        self.trainerId = trainerId
        self.workoutTemplateId = workoutTemplateId
        self.status = status.rawValue
        self.startTime = startTime
        self.endTime = endTime
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        clientId = unsafeData["client_id"] as? String ?? ""
        trainerId = unsafeData["trainer_id"] as? String ?? ""
        workoutTemplateId = unsafeData["workout_template_id"] as? String
        status = unsafeData["status"] as? String ?? WorkoutSessionStatus.planned.rawValue
        startTime = unsafeData["start_time"] as? Double ?? Date().timeIntervalSince1970
        endTime = unsafeData["end_time"] as? Double
        notes = unsafeData["notes"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["client_id"] = clientId
        dict["trainer_id"] = trainerId
        dict["workout_template_id"] = workoutTemplateId
        dict["status"] = status
        dict["start_time"] = startTime
        dict["end_time"] = endTime
        dict["notes"] = notes
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        clientId: String,
        trainerId: String,
        workoutTemplateId: String? = nil,
        status: WorkoutSessionStatus = .planned,
        startTime: Double = Date().timeIntervalSince1970,
        notes: String? = nil
    ) async throws -> WorkoutSession {
        let session = WorkoutSession(
            clientId: clientId,
            trainerId: trainerId,
            workoutTemplateId: workoutTemplateId,
            status: status,
            startTime: startTime,
            notes: notes
        )
        
        try await session.save()
        return session
    }
    
    func update(
        status: WorkoutSessionStatus? = nil,
        startTime: Double? = nil,
        endTime: Double? = nil,
        notes: String? = nil
    ) async throws -> WorkoutSession {
        if let status = status { self.status = status.rawValue }
        if let startTime = startTime { self.startTime = startTime }
        if let endTime = endTime { self.endTime = endTime }
        if let notes = notes { self.notes = notes }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Session Management
    
    func start() async throws -> WorkoutSession {
        guard sessionStatus == .planned else {
            throw NSError(domain: "WorkoutSession", code: 400, userInfo: [NSLocalizedDescriptionKey: "Only planned sessions can be started"])
        }
        
        sessionStatus = .inProgress
        return try await update(status: .inProgress, startTime: Date().timeIntervalSince1970)
    }
    
    func complete(notes: String? = nil) async throws -> WorkoutSession {
        guard sessionStatus == .inProgress else {
            throw NSError(domain: "WorkoutSession", code: 400, userInfo: [NSLocalizedDescriptionKey: "Only in-progress sessions can be completed"])
        }
        
        sessionStatus = .completed
        return try await update(status: .completed, endTime: Date().timeIntervalSince1970, notes: notes)
    }
    
    func cancel(notes: String? = nil) async throws -> WorkoutSession {
        guard sessionStatus != .completed && sessionStatus != .cancelled else {
            throw NSError(domain: "WorkoutSession", code: 400, userInfo: [NSLocalizedDescriptionKey: "Completed or cancelled sessions cannot be cancelled again"])
        }
        
        sessionStatus = .cancelled
        return try await update(status: .cancelled, endTime: Date().timeIntervalSince1970, notes: notes)
    }
    
    // MARK: - Query Helpers
    
    static func findByClient(_ clientId: String) async throws -> [WorkoutSession] {
        return try await database.collections.get(table: table)
            .query(where: ["client_id == ?", clientId])
            .orderBy("start_time", isDescending: true)
            .fetchAll()
    }
    
    static func findByTrainer(_ trainerId: String) async throws -> [WorkoutSession] {
        return try await database.collections.get(table: table)
            .query(where: ["trainer_id == ?", trainerId])
            .orderBy("start_time", isDescending: true)
            .fetchAll()
    }
    
    static func findUpcomingSessions(userId: String) async throws -> [WorkoutSession] {
        let now = Date().timeIntervalSince1970
        return try await database.collections.get(table: table)
            .query(where: ["(client_id == ? OR trainer_id == ?) AND start_time > ? AND status != ?", 
                          userId, userId, now, WorkoutSessionStatus.completed.rawValue])
            .orderBy("start_time")
            .fetchAll()
    }
    
    // MARK: - Relationships Helpers
    
    func getClient() async throws -> User? {
        return try await client.fetch()
    }
    
    func getTrainer() async throws -> User? {
        return try await trainer.fetch()
    }
    
    func getWorkoutTemplate() async throws -> WorkoutTemplate? {
        return try await workoutTemplate.fetch()
    }
    
    func getExerciseLogs() async throws -> [ClientExerciseLog] {
        return try await exerciseLogs.fetch()
    }
    
    // MARK: - Exercise Log Management
    
    func addExerciseLog(
        exercise: Exercise,
        templateExercise: WorkoutTemplateExercise? = nil,
        orderIndex: Int = 0,
        notes: String? = nil
    ) async throws -> ClientExerciseLog {
        let log = ClientExerciseLog(
            workoutSessionId: id,
            exerciseId: exercise.id,
            workoutTemplateExerciseId: templateExercise?.id,
            orderIndex: orderIndex,
            notes: notes
        )
        
        try await log.save()
        return log
    }
}
