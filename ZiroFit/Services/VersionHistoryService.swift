import Foundation
import CloudKit
import Combine

@MainActor
class VersionHistoryService: ObservableObject {
    static let shared = VersionHistoryService()
    
    private let container: CKContainer
    private let database: CKDatabase
    private let zoneID: CKRecordZone.ID
    
    // Published properties
    @Published var versions: [FontVersion] = []
    @Published var isLoading = false
    @Published var error: Error?
    
    // For real-time updates
    private var cancellables = Set<AnyCancellable>()
    private var notificationSubscription: AnyCancellable?
    
    private init() {
        self.container = CKContainer(identifier: "iCloud.com.ziro.fit")
        self.database = container.privateCloudDatabase
        self.zoneID = CKRecordZone.ID(zoneName: "FontVersions", ownerName: CKCurrentUserDefaultName)
        
        setupNotificationHandling()
    }
    
    // MARK: - Public Methods
    
    func fetchVersions(for fontID: String) async {
        isLoading = true
        error = nil
        
        do {
            // Check if zone exists, create if not
            try await ensureZoneExists()
            
            // Create a query to fetch versions for this font
            let predicate = NSPredicate(format: "fontID == %@", fontID)
            let query = CKQuery(recordType: "FontVersion", predicate: predicate)
            query.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            
            let (matchResults, _) = try await database.records(matching: query)
            
            // Convert records to FontVersion objects
            var loadedVersions: [FontVersion] = []
            for result in matchResults {
                let record = try result.1.get()
                if let version = FontVersion(from: record) {
                    loadedVersions.append(version)
                }
            }
            
            versions = loadedVersions
            
        } catch {
            self.error = error
            print("Error fetching versions: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    func saveVersion(_ version: FontVersion) async throws -> FontVersion {
        // Ensure zone exists
        try await ensureZoneExists()
        
        // Create or update record
        let record: CKRecord
        if let versionID = version.id {
            record = try await database.record(for: CKRecord.ID(recordName: versionID, zoneID: zoneID))
        } else {
            record = CKRecord(recordType: "FontVersion", recordID: CKRecord.ID(zoneID: zoneID))
        }
        
        // Set record values
        record["fontID"] = version.fontID
        record["versionNumber"] = version.versionNumber
        record["fontName"] = version.fontName
        record["fontData"] = version.fontData
        record["metadata"] = version.metadata
        record["changeDescription"] = version.changeDescription
        record["authorID"] = version.authorID
        record["authorName"] = version.authorName
        
        // Save the record
        let savedRecord = try await database.save(record)
        
        // Update local cache
        if let index = versions.firstIndex(where: { $0.id == version.id }) {
            versions[index] = FontVersion(from: savedRecord) ?? version
        } else {
            if let newVersion = FontVersion(from: savedRecord) {
                versions.insert(newVersion, at: 0)
            }
        }
        
        return version
    }
    
    func restoreVersion(_ version: FontVersion) async throws -> FontVersion {
        // Create a new version based on the restored one
        var newVersion = version
        newVersion.id = nil
        newVersion.versionNumber = (versions.max(by: { $0.versionNumber < $1.versionNumber })?.versionNumber ?? 0) + 1
        newVersion.changeDescription = "Restored from version \(version.versionNumber)"
        newVersion.timestamp = Date()
        
        // Save the restored version
        return try await saveVersion(newVersion)
    }
    
    func deleteVersion(_ version: FontVersion) async throws {
        guard let versionID = version.id else { return }
        
        let recordID = CKRecord.ID(recordName: versionID, zoneID: zoneID)
        try await database.deleteRecord(withID: recordID)
        
        // Update local cache
        versions.removeAll { $0.id == versionID }
    }
    
    // MARK: - Private Methods
    
    private func ensureZoneExists() async throws {
        do {
            _ = try await database.recordZone(for: zoneID)
        } catch {
            // Zone doesn't exist, create it
            let zone = CKRecordZone(zoneID: zoneID)
            _ = try await database.modifyRecordZones(saving: [zone], deleting: [])
        }
    }
    
    private func setupNotificationHandling() {
        // Subscribe to CloudKit changes
        let subscription = CKDatabaseSubscription(subscriptionID: "font-version-changes")
        
        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        subscription.notificationInfo = notificationInfo
        
        Task {
            do {
                _ = try await database.modifySubscriptions(saving: [subscription], deleting: [])
                
                // Subscribe to notifications
                notificationSubscription = NotificationCenter.default.publisher(
                    for: .CKDatabaseNotification
                )
                .sink { [weak self] _ in
                    Task { [weak self] in
                        await self?.handlePushNotification()
                    }
                }
                
            } catch {
                print("Failed to subscribe to CloudKit changes: \(error)")
            }
        }
    }
    
    private func handlePushNotification() async {
        // Handle push notification and update UI
        print("Received CloudKit notification")
        // In a real app, you would fetch changes here
    }
}

// MARK: - Models

struct FontVersion: Identifiable, Codable, Equatable {
    var id: String?
    let fontID: String
    let versionNumber: Int
    let fontName: String
    let fontData: Data
    let metadata: [String: Any]
    let changeDescription: String
    let authorID: String
    let authorName: String
    let timestamp: Date
    
    // MARK: - Initializers
    
    init(
        id: String? = nil,
        fontID: String,
        versionNumber: Int,
        fontName: String,
        fontData: Data,
        metadata: [String: Any],
        changeDescription: String,
        authorID: String,
        authorName: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.fontID = fontID
        self.versionNumber = versionNumber
        self.fontName = fontName
        self.fontData = fontData
        self.metadata = metadata
        self.changeDescription = changeDescription
        self.authorID = authorID
        self.authorName = authorName
        self.timestamp = timestamp
    }
    
    init?(from record: CKRecord) {
        guard let fontID = record["fontID"] as? String,
              let versionNumber = record["versionNumber"] as? Int,
              let fontName = record["fontName"] as? String,
              let fontData = record["fontData"] as? Data,
              let metadata = record["metadata"] as? [String: Any],
              let changeDescription = record["changeDescription"] as? String,
              let authorID = record["authorID"] as? String,
              let authorName = record["authorName"] as? String,
              let creationDate = record.creationDate else {
            return nil
        }
        
        self.id = record.recordID.recordName
        self.fontID = fontID
        self.versionNumber = versionNumber
        self.fontName = fontName
        self.fontData = fontData
        self.metadata = metadata
        self.changeDescription = changeDescription
        self.authorID = authorID
        self.authorName = authorName
        self.timestamp = creationDate
    }
    
    // MARK: - Codable
    
    enum CodingKeys: String, CodingKey {
        case id, fontID, versionNumber, fontName, fontData, metadata, changeDescription, authorID, authorName, timestamp
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        fontID = try container.decode(String.self, forKey: .fontID)
        versionNumber = try container.decode(Int.self, forKey: .versionNumber)
        fontName = try container.decode(String.self, forKey: .fontName)
        fontData = try container.decode(Data.self, forKey: .fontData)
        metadata = try container.decode([String: String].self, forKey: .metadata)
        changeDescription = try container.decode(String.self, forKey: .changeDescription)
        authorID = try container.decode(String.self, forKey: .authorID)
        authorName = try container.decode(String.self, forKey: .authorName)
        timestamp = try container.decodeIfPresent(Date.self, forKey: .timestamp) ?? Date()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(id, forKey: .id)
        try container.encode(fontID, forKey: .fontID)
        try container.encode(versionNumber, forKey: .versionNumber)
        try container.encode(fontName, forKey: .fontName)
        try container.encode(fontData, forKey: .fontData)
        try container.encode(metadata as? [String: String] ?? [:], forKey: .metadata)
        try container.encode(changeDescription, forKey: .changeDescription)
        try container.encode(authorID, forKey: .authorID)
        try container.encode(authorName, forKey: .authorName)
        try container.encode(timestamp, forKey: .timestamp)
    }
    
    // MARK: - Equatable
    
    static func == (lhs: FontVersion, rhs: FontVersion) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Preview Data

extension FontVersion {
    static var preview: FontVersion {
        FontVersion(
            fontID: "font-123",
            versionNumber: 1,
            fontName: "Avenir",
            fontData: Data(),
            metadata: [:],
            changeDescription: "Initial version",
            authorID: "user-123",
            authorName: "John Doe"
        )
    }
}
