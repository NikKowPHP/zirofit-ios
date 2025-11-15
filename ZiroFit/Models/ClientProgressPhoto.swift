import Foundation
import WatermelonDB

final class ClientProgressPhoto: Model, Identifiable {
    static var table: String { "client_progress_photos" }
    
    @field var clientId: String
    @field var photoDate: Double
    @field var imagePath: String
    @field var caption: String?
    @field var createdAt: Double
    @field var updatedAt: Double
    @field var deletedAt: Double?
    
    @lazy var client = belongsTo(Client.self, "client_id")
    
    var date: Date {
        get { Date(timeIntervalSince1970: photoDate) }
        set { photoDate = newValue.timeIntervalSince1970 }
    }
    
    init(
        clientId: String,
        date: Date = Date(),
        imagePath: String,
        caption: String? = nil,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970,
        deletedAt: Double? = nil
    ) {
        self.clientId = clientId
        self.photoDate = date.timeIntervalSince1970
        self.imagePath = imagePath
        self.caption = caption
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
    
    required init(unsafeData: [String : Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        clientId = unsafeData["client_id"] as? String ?? ""
        photoDate = unsafeData["photo_date"] as? Double ?? Date().timeIntervalSince1970
        imagePath = unsafeData["image_path"] as? String ?? ""
        caption = unsafeData["caption"] as? String
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
        deletedAt = unsafeData["deleted_at"] as? Double
    }
    
    override func encode() -> [String : Any] {
        var dict = super.encode()
        dict["client_id"] = clientId
        dict["photo_date"] = photoDate
        dict["image_path"] = imagePath
        dict["caption"] = caption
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
        imagePath: String,
        caption: String? = nil
    ) async throws -> ClientProgressPhoto {
        let photo = ClientProgressPhoto(
            clientId: clientId,
            date: date,
            imagePath: imagePath,
            caption: caption
        )
        
        try await photo.save()
        return photo
    }
    
    func update(
        date: Date? = nil,
        imagePath: String? = nil,
        caption: String? = nil
    ) async throws -> ClientProgressPhoto {
        if let date = date { photoDate = date.timeIntervalSince1970 }
        if let imagePath = imagePath { self.imagePath = imagePath }
        if let caption = caption { self.caption = caption }
        
        updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    static func findByClient(_ clientId: String) async throws -> [ClientProgressPhoto] {
        try await database.collections.get(table: table)
            .query(where: ["client_id == ?", clientId])
            .orderBy("photo_date", isDescending: true)
            .fetchAll()
    }
}

