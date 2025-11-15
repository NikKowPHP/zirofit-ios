import Foundation
import WatermelonDB

final class ClientExerciseLog: Model {
    static var table: String { "client_exercise_logs" }
    
    @field var workoutSessionId: String
    @field var exerciseId: String
    @field var workoutTemplateExerciseId: String?
    @field var orderIndex: Int
    @field var setsCompleted: Int
    @field var notes: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var workoutSession = belongsTo(WorkoutSession.self, "workout_session_id")
    @lazy var exercise = belongsTo(Exercise.self, "exercise_id")
    @lazy var templateExercise = belongsTo(WorkoutTemplateExercise.self, "workout_template_exercise_id")
    @lazy var exerciseSets = children(ExerciseSet.self, "exercise_log_id")
    
    // MARK: - Initialization
    
    init(
        workoutSessionId: String,
        exerciseId: String,
        workoutTemplateExerciseId: String? = nil,
        orderIndex: Int = 0,
        setsCompleted: Int = 0,
        notes: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.workoutSessionId = workoutSessionId
        self.exerciseId = exerciseId
        self.workoutTemplateExerciseId = workoutTemplateExerciseId
        self.orderIndex = orderIndex
        self.setsCompleted = setsCompleted
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        workoutSessionId = unsafeData["workout_session_id"] as? String ?? ""
        exerciseId = unsafeData["exercise_id"] as? String ?? ""
        workoutTemplateExerciseId = unsafeData["workout_template_exercise_id"] as? String
        orderIndex = unsafeData["order_index"] as? Int ?? 0
        setsCompleted = unsafeData["sets_completed"] as? Int ?? 0
        notes = unsafeData["notes"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["workout_session_id"] = workoutSessionId
        dict["exercise_id"] = exerciseId
        dict["workout_template_exercise_id"] = workoutTemplateExerciseId
        dict["order_index"] = orderIndex
        dict["sets_completed"] = setsCompleted
        dict["notes"] = notes
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        workoutSessionId: String,
        exerciseId: String,
        workoutTemplateExerciseId: String? = nil,
        orderIndex: Int = 0,
        notes: String? = nil
    ) async throws -> ClientExerciseLog {
        let log = ClientExerciseLog(
            workoutSessionId: workoutSessionId,
            exerciseId: exerciseId,
            workoutTemplateExerciseId: workoutTemplateExerciseId,
            orderIndex: orderIndex,
            notes: notes
        )
        
        try await log.save()
        return log
    }
    
    func update(
        orderIndex: Int? = nil,
        notes: String? = nil
    ) async throws -> ClientExerciseLog {
        if let orderIndex = orderIndex { self.orderIndex = orderIndex }
        if let notes = notes { self.notes = notes }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Exercise Set Management
    
    func addSet(
        setNumber: Int,
        weightKg: Double? = nil,
        reps: Int? = nil,
        rpe: Double? = nil,
        notes: String? = nil
    ) async throws -> ExerciseSet {
        let exerciseSet = ExerciseSet(
            exerciseLogId: id,
            setNumber: setNumber,
            weightKg: weightKg,
            reps: reps,
            rpe: rpe,
            notes: notes,
            completedAt: Date().timeIntervalSince1970
        )
        
        try await exerciseSet.save()
        
        // Update sets completed count
        setsCompleted = try await getExerciseSets().count
        try await save()
        
        return exerciseSet
    }
    
    func removeSet(_ exerciseSet: ExerciseSet) async throws {
        try await exerciseSet.delete()
        
        // Update sets completed count
        setsCompleted = try await getExerciseSets().count
        try await save()
    }
    
    // MARK: - Query Helpers
    
    static func findByWorkoutSession(_ sessionId: String) async throws -> [ClientExerciseLog] {
        return try await database.collections.get(table: table)
            .query(where: ["workout_session_id == ?", sessionId])
            .orderBy("order_index")
            .fetchAll()
    }
    
    static func findByExercise(_ exerciseId: String) async throws -> [ClientExerciseLog] {
        return try await database.collections.get(table: table)
            .query(where: ["exercise_id == ?", exerciseId])
            .orderBy("created_at", isDescending: true)
            .fetchAll()
    }
    
    // MARK: - Relationships Helpers
    
    func getWorkoutSession() async throws -> WorkoutSession? {
        return try await workoutSession.fetch()
    }
    
    func getExercise() async throws -> Exercise? {
        return try await exercise.fetch()
    }
    
    func getTemplateExercise() async throws -> WorkoutTemplateExercise? {
        return try await templateExercise.fetch()
    }
    
    func getExerciseSets() async throws -> [ExerciseSet] {
        return try await exerciseSets.fetch()
    }
    
    // MARK: - Progress Tracking
    
    func getBestSet() async throws -> ExerciseSet? {
        let sets = try await getExerciseSets()
        return sets.max { set1, set2 in
            let value1 = (set1.weightKg ?? 0) * Double(set1.reps ?? 0)
            let value2 = (set2.weightKg ?? 0) * Double(set2.reps ?? 0)
            return value1 < value2
        }
    }
    
    func getTotalVolume() async throws -> Double {
        let sets = try await getExerciseSets()
        return sets.reduce(0) { total, set in
            let weight = set.weightKg ?? 0
            let reps = Double(set.reps ?? 0)
            return total + (weight * reps)
        }
    }
}
