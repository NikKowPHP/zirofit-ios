import Foundation
import WatermelonDB

enum BookingStatus: String, Codable {
    case scheduled = "SCHEDULED"
    case confirmed = "CONFIRMED"
    case cancelled = "CANCELLED"
    case completed = "COMPLETED"
}

final class Booking: Model {
    static var table: String { "bookings" }
    
    @field var clientId: String
    @field var trainerId: String
    @field var workoutSessionId: String?
    @field var title: String
    @field var description: String?
    @field var startTime: Double
    @field var endTime: Double
    @field var status: String
    @field var location: String?
    @field var notes: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var client = belongsTo(User.self, "client_id")
    @lazy var trainer = belongsTo(User.self, "trainer_id")
    @lazy var workoutSession = belongsTo(WorkoutSession.self, "workout_session_id")
    
    // Computed properties
    var bookingStatus: BookingStatus {
        get { return BookingStatus(rawValue: status) ?? .scheduled }
        set { status = newValue.rawValue }
    }
    
    var duration: TimeInterval {
        return endTime - startTime
    }
    
    var startDate: Date {
        return Date(timeIntervalSince1970: startTime)
    }
    
    var endDate: Date {
        return Date(timeIntervalSince1970: endTime)
    }
    
    // MARK: - Initialization
    
    init(
        clientId: String,
        trainerId: String,
        workoutSessionId: String? = nil,
        title: String,
        description: String? = nil,
        startTime: Double,
        endTime: Double,
        status: BookingStatus = .scheduled,
        location: String? = nil,
        notes: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.clientId = clientId
        self.trainerId = trainerId
        self.workoutSessionId = workoutSessionId
        self.title = title
        self.description = description
        self.startTime = startTime
        self.endTime = endTime
        self.status = status.rawValue
        self.location = location
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        clientId = unsafeData["client_id"] as? String ?? ""
        trainerId = unsafeData["trainer_id"] as? String ?? ""
        workoutSessionId = unsafeData["workout_session_id"] as? String
        title = unsafeData["title"] as? String ?? ""
        description = unsafeData["description"] as? String
        startTime = unsafeData["start_time"] as? Double ?? Date().timeIntervalSince1970
        endTime = unsafeData["end_time"] as? Double ?? Date().timeIntervalSince1970
        status = unsafeData["status"] as? String ?? BookingStatus.scheduled.rawValue
        location = unsafeData["location"] as? String
        notes = unsafeData["notes"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["client_id"] = clientId
        dict["trainer_id"] = trainerId
        dict["workout_session_id"] = workoutSessionId
        dict["title"] = title
        dict["description"] = description
        dict["start_time"] = startTime
        dict["end_time"] = endTime
        dict["status"] = status
        dict["location"] = location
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
        workoutSessionId: String? = nil,
        title: String,
        description: String? = nil,
        startTime: Double,
        endTime: Double,
        status: BookingStatus = .scheduled,
        location: String? = nil,
        notes: String? = nil
    ) async throws -> Booking {
        let booking = Booking(
            clientId: clientId,
            trainerId: trainerId,
            workoutSessionId: workoutSessionId,
            title: title,
            description: description,
            startTime: startTime,
            endTime: endTime,
            status: status,
            location: location,
            notes: notes
        )
        
        try await booking.save()
        return booking
    }
    
    func update(
        title: String? = nil,
        description: String? = nil,
        startTime: Double? = nil,
        endTime: Double? = nil,
        status: BookingStatus? = nil,
        location: String? = nil,
        notes: String? = nil
    ) async throws -> Booking {
        if let title = title { self.title = title }
        if let description = description { self.description = description }
        if let startTime = startTime { self.startTime = startTime }
        if let endTime = endTime { self.endTime = endTime }
        if let status = status { self.status = status.rawValue }
        if let location = location { self.location = location }
        if let notes = notes { self.notes = notes }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByClient(_ clientId: String) async throws -> [Booking] {
        return try await database.collections.get(table: table)
            .query(where: ["client_id == ?", clientId])
            .orderBy("start_time")
            .fetchAll()
    }
    
    static func findByTrainer(_ trainerId: String) async throws -> [Booking] {
        return try await database.collections.get(table: table)
            .query(where: ["trainer_id == ?", trainerId])
            .orderBy("start_time")
            .fetchAll()
    }
    
    static func findByDateRange(startDate: Date, endDate: Date) async throws -> [Booking] {
        let startTime = startDate.timeIntervalSince1970
        let endTime = endDate.timeIntervalSince1970
        
        return try await database.collections.get(table: table)
            .query(where: ["start_time >= ? AND start_time <= ?", startTime, endTime])
            .orderBy("start_time")
            .fetchAll()
    }
    
    static func findByDate(_ date: Date) async throws -> [Booking] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        return try await findByDateRange(startDate: startOfDay, endDate: endOfDay)
    }
    
    // MARK: - Relationships Helpers
    
    func getClient() async throws -> User? {
        return try await client.fetch()
    }
    
    func getTrainer() async throws -> User? {
        return try await trainer.fetch()
    }
    
    func getWorkoutSession() async throws -> WorkoutSession? {
        return try await workoutSession.fetch()
    }
}

