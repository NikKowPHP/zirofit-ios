import Foundation
import WatermelonDB

final class WorkoutTemplateExercise: Model {
    static var table: String { "workout_template_exercises" }
    
    @field var workoutTemplateId: String
    @field var exerciseId: String
    @field var orderIndex: Int
    @field var typeRaw: String?
    @field var sets: Int?
    @field var repetitions: String?
    @field var targetRIR: Int?
    @field var durationSeconds: Int?
    @field var restSeconds: Int?
    @field var notes: String?
    
    // Relationships
    @lazy var workoutTemplate = belongsTo(WorkoutTemplate.self, "workout_template_id")
    @lazy var exercise = belongsTo(Exercise.self, "exercise_id")
    @lazy var exerciseLogs = children(ClientExerciseLog.self, "workout_template_exercise_id")
    
    enum StepType: String, CaseIterable, Codable {
        case exercise = "EXERCISE"
        case rest = "REST"
    }
    
    var type: StepType {
        get { StepType(rawValue: typeRaw ?? StepType.exercise.rawValue) ?? .exercise }
        set { typeRaw = newValue.rawValue }
    }
    
    // MARK: - Initialization
    
    init(
        workoutTemplateId: String,
        exerciseId: String,
        orderIndex: Int = 0,
        type: StepType = .exercise,
        sets: Int? = nil,
        repetitions: String? = nil,
        targetRIR: Int? = nil,
        durationSeconds: Int? = nil,
        restSeconds: Int? = nil,
        notes: String? = nil
    ) {
        self.workoutTemplateId = workoutTemplateId
        self.exerciseId = exerciseId
        self.orderIndex = orderIndex
        self.typeRaw = type.rawValue
        self.sets = sets
        self.repetitions = repetitions
        self.targetRIR = targetRIR
        self.durationSeconds = durationSeconds
        self.restSeconds = restSeconds
        self.notes = notes
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        workoutTemplateId = unsafeData["workout_template_id"] as? String ?? ""
        exerciseId = unsafeData["exercise_id"] as? String ?? ""
        orderIndex = unsafeData["order_index"] as? Int ?? 0
        typeRaw = unsafeData["type"] as? String
        sets = unsafeData["sets"] as? Int
        repetitions = unsafeData["repetitions"] as? String
        targetRIR = unsafeData["target_rir"] as? Int
        durationSeconds = unsafeData["duration_seconds"] as? Int
        restSeconds = unsafeData["rest_seconds"] as? Int
        notes = unsafeData["notes"] as? String
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["workout_template_id"] = workoutTemplateId
        dict["exercise_id"] = exerciseId
        dict["order_index"] = orderIndex
        dict["type"] = typeRaw
        dict["sets"] = sets
        dict["repetitions"] = repetitions
        dict["target_rir"] = targetRIR
        dict["duration_seconds"] = durationSeconds
        dict["rest_seconds"] = restSeconds
        dict["notes"] = notes
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        workoutTemplateId: String,
        exerciseId: String,
        orderIndex: Int = 0,
        type: StepType = .exercise,
        sets: Int? = nil,
        repetitions: String? = nil,
        targetRIR: Int? = nil,
        durationSeconds: Int? = nil,
        restSeconds: Int? = nil,
        notes: String? = nil
    ) async throws -> WorkoutTemplateExercise {
        let templateExercise = WorkoutTemplateExercise(
            workoutTemplateId: workoutTemplateId,
            exerciseId: exerciseId,
            orderIndex: orderIndex,
            type: type,
            sets: sets,
            repetitions: repetitions,
            targetRIR: targetRIR,
            durationSeconds: durationSeconds,
            restSeconds: restSeconds,
            notes: notes
        )
        
        try await templateExercise.save()
        return templateExercise
    }
    
    func update(
        orderIndex: Int? = nil,
        type: StepType? = nil,
        sets: Int? = nil,
        repetitions: String? = nil,
        targetRIR: Int? = nil,
        durationSeconds: Int? = nil,
        restSeconds: Int? = nil,
        notes: String? = nil
    ) async throws -> WorkoutTemplateExercise {
        if let orderIndex = orderIndex { self.orderIndex = orderIndex }
        if let type = type { self.typeRaw = type.rawValue }
        if let sets = sets { self.sets = sets }
        if let repetitions = repetitions { self.repetitions = repetitions }
        if let targetRIR = targetRIR { self.targetRIR = targetRIR }
        if let durationSeconds = durationSeconds { self.durationSeconds = durationSeconds }
        if let restSeconds = restSeconds { self.restSeconds = restSeconds }
        if let notes = notes { self.notes = notes }
        
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByWorkoutTemplate(_ templateId: String) async throws -> [WorkoutTemplateExercise] {
        return try await database.collections.get(table: table)
            .query(where: ["workout_template_id == ?", templateId])
            .orderBy("order_index")
            .fetchAll()
    }
    
    static func findByExercise(_ exerciseId: String) async throws -> [WorkoutTemplateExercise] {
        return try await database.collections.get(table: table)
            .query(where: ["exercise_id == ?", exerciseId])
            .fetchAll()
    }
    
    // MARK: - Relationships Helpers
    
    func getWorkoutTemplate() async throws -> WorkoutTemplate? {
        return try await workoutTemplate.fetch()
    }
    
    func getExercise() async throws -> Exercise? {
        return try await exercise.fetch()
    }
    
    func getExerciseLogs() async throws -> [ClientExerciseLog] {
        return try await exerciseLogs.fetch()
    }
}
