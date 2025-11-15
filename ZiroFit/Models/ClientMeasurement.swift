import Foundation
import WatermelonDB

final class ClientMeasurement: Model, Identifiable {
    static var table: String { "client_measurements" }
    
    @field var clientId: String
    @field var measurementDate: Double
    @field var weightKg: Double?
    @field var bodyFatPercentage: Double?
    @field var notes: String?
    @field var customMetrics: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    @field var deletedAt: Double?
    
    @lazy var client = belongsTo(Client.self, "client_id")
    
    var date: Date {
        get { Date(timeIntervalSince1970: measurementDate) }
        set { measurementDate = newValue.timeIntervalSince1970 }
    }
    
    init(
        clientId: String,
        date: Date = Date(),
        weightKg: Double? = nil,
        bodyFatPercentage: Double? = nil,
        notes: String? = nil,
        customMetrics: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970,
        deletedAt: Double? = nil
    ) {
        self.clientId = clientId
        self.measurementDate = date.timeIntervalSince1970
        self.weightKg = weightKg
        self.bodyFatPercentage = bodyFatPercentage
        self.notes = notes
        self.customMetrics = customMetrics
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
    
    required init(unsafeData: [String : Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        clientId = unsafeData["client_id"] as? String ?? ""
        measurementDate = unsafeData["measurement_date"] as? Double ?? Date().timeIntervalSince1970
        weightKg = unsafeData["weight_kg"] as? Double
        bodyFatPercentage = unsafeData["body_fat_percentage"] as? Double
        notes = unsafeData["notes"] as? String
        customMetrics = unsafeData["custom_metrics"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
        deletedAt = unsafeData["deleted_at"] as? Double
    }
    
    override func encode() -> [String : Any] {
        var dict = super.encode()
        dict["client_id"] = clientId
        dict["measurement_date"] = measurementDate
        dict["weight_kg"] = weightKg
        dict["body_fat_percentage"] = bodyFatPercentage
        dict["notes"] = notes
        dict["custom_metrics"] = customMetrics
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        dict["deleted_at"] = deletedAt
        return dict
    }
    
    // MARK: - CRUD
    
    @discardableResult
    static func create(
        clientId: String,
        date: Date = Date(),
        weightKg: Double? = nil,
        bodyFatPercentage: Double? = nil,
        notes: String? = nil,
        customMetrics: String? = nil
    ) async throws -> ClientMeasurement {
        let measurement = ClientMeasurement(
            clientId: clientId,
            date: date,
            weightKg: weightKg,
            bodyFatPercentage: bodyFatPercentage,
            notes: notes,
            customMetrics: customMetrics
        )
        
        try await measurement.save()
        return measurement
    }
    
    func update(
        date: Date? = nil,
        weightKg: Double? = nil,
        bodyFatPercentage: Double? = nil,
        notes: String? = nil,
        customMetrics: String? = nil
    ) async throws -> ClientMeasurement {
        if let date = date { measurementDate = date.timeIntervalSince1970 }
        if let weightKg = weightKg { self.weightKg = weightKg }
        if let bodyFatPercentage = bodyFatPercentage { self.bodyFatPercentage = bodyFatPercentage }
        if let notes = notes { self.notes = notes }
        if let customMetrics = customMetrics { self.customMetrics = customMetrics }
        
        updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    static func findByClient(_ clientId: String) async throws -> [ClientMeasurement] {
        try await database.collections.get(table: table)
            .query(where: ["client_id == ?", clientId])
            .orderBy("measurement_date", isDescending: true)
            .fetchAll()
    }
}

