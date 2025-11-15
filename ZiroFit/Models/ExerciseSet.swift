import Foundation
import WatermelonDB

final class ExerciseSet: Model {
    static var table: String { "exercise_sets" }
    
    @field var exerciseLogId: String
    @field var setNumber: Int
    @field var weightKg: Double?
    @field var reps: Int?
    @field var rpe: Double?
    @field var notes: String?
    @field var completedAt: Double
    
    // Relationships
    @lazy var exerciseLog = belongsTo(ClientExerciseLog.self, "exercise_log_id")
    
    // Computed properties
    var volume: Double? {
        guard let weight = weightKg, let reps = reps else { return nil }
        return weight * Double(reps)
    }
    
    var intensity: Double? {
        // Simple RPE-based intensity calculation (1-10 scale)
        return rpe.map { $0 / 10.0 }
    }
    
    // MARK: - Initialization
    
    init(
        exerciseLogId: String,
        setNumber: Int,
        weightKg: Double? = nil,
        reps: Int? = nil,
        rpe: Double? = nil,
        notes: String? = nil,
        completedAt: Double = Date().timeIntervalSince1970
    ) {
        self.exerciseLogId = exerciseLogId
        self.setNumber = setNumber
        self.weightKg = weightKg
        self.reps = reps
        self.rpe = rpe
        self.notes = notes
        self.completedAt = completedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        exerciseLogId = unsafeData["exercise_log_id"] as? String ?? ""
        setNumber = unsafeData["set_number"] as? Int ?? 0
        weightKg = unsafeData["weight_kg"] as? Double
        reps = unsafeData["reps"] as? Int
        rpe = unsafeData["rpe"] as? Double
        notes = unsafeData["notes"] as? String
        completedAt = unsafeData["completed_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["exercise_log_id"] = exerciseLogId
        dict["set_number"] = setNumber
        dict["weight_kg"] = weightKg
        dict["reps"] = reps
        dict["rpe"] = rpe
        dict["notes"] = notes
        dict["completed_at"] = completedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        exerciseLogId: String,
        setNumber: Int,
        weightKg: Double? = nil,
        reps: Int? = nil,
        rpe: Double? = nil,
        notes: String? = nil
    ) async throws -> ExerciseSet {
        let exerciseSet = ExerciseSet(
            exerciseLogId: exerciseLogId,
            setNumber: setNumber,
            weightKg: weightKg,
            reps: reps,
            rpe: rpe,
            notes: notes
        )
        
        try await exerciseSet.save()
        return exerciseSet
    }
    
    func update(
        weightKg: Double? = nil,
        reps: Int? = nil,
        rpe: Double? = nil,
        notes: String? = nil
    ) async throws -> ExerciseSet {
        if let weightKg = weightKg { self.weightKg = weightKg }
        if let reps = reps { self.reps = reps }
        if let rpe = rpe { self.rpe = rpe }
        if let notes = notes { self.notes = notes }
        
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByExerciseLog(_ exerciseLogId: String) async throws -> [ExerciseSet] {
        return try await database.collections.get(table: table)
            .query(where: ["exercise_log_id == ?", exerciseLogId])
            .orderBy("set_number")
            .fetchAll()
    }
    
    static func findBestSet(forExercise exerciseId: String, userId: String) async throws -> ExerciseSet? {
        // This is a simplified example - in a real app, you'd want to join with exercise_logs and workout_sessions
        // to ensure you're only getting sets for the specified user
        let query = """
        SELECT es.* 
        FROM exercise_sets es
        JOIN client_exercise_logs cel ON es.exercise_log_id = cel.id
        JOIN workout_sessions ws ON cel.workout_session_id = ws.id
        WHERE cel.exercise_id = ? AND ws.client_id = ?
        ORDER BY (es.weight_kg * es.reps) DESC
        LIMIT 1
        """
        
        let result = try await database.collections.get(table: table)
            .query(where: ["exercise_id = ? AND client_id = ?", exerciseId, userId])
            .orderBy("weight_kg * reps", isDescending: true)
            .limit(1)
            .fetchOne()
        
        return result as? ExerciseSet
    }
    
    // MARK: - Relationships Helpers
    
    func getExerciseLog() async throws -> ClientExerciseLog? {
        return try await exerciseLog.fetch()
    }
    
    // MARK: - Progress Tracking
    
    func isPersonalBest(comparingTo otherSets: [ExerciseSet]) -> Bool {
        guard let currentVolume = volume, currentVolume > 0 else { return false }
        
        return !otherSets.contains { otherSet in
            guard let otherVolume = otherSet.volume else { return false }
            return otherVolume > currentVolume
        }
    }
    
    func getEstimated1RM() -> Double? {
        guard let weight = weightKg, let reps = reps, reps > 0 else { return nil }
        
        // Using the Epley formula for 1RM estimation: weight * (1 + reps/30)
        return weight * (1.0 + Double(reps) / 30.0)
    }
}
