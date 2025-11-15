import CloudKit
import Combine

class FontSyncService: ObservableObject {
    static let shared = FontSyncService()
    
    private let container = CKContainer(identifier: "iCloud.com.ziro.fit")
    private let database = CKContainer(identifier: "iCloud.com.ziro.fit").privateCloudDatabase
    
    // Record Types
    private let fontPairRecordType = "FontPair"
    private let userPreferenceRecordType = "FontPreference"
    
    // Published Properties
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncError: Error?
    @Published var isCloudAvailable = false
    
    // Private
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults = UserDefaults.standard
    private let lastSyncKey = "lastFontSyncDate"
    
    private init() {
        checkAccountStatus()
        setupObservers()
    }
    
    // MARK: - Public Methods
    
    func sync(force: Bool = false) async {
        guard isCloudAvailable else { return }
        guard !isSyncing else { return }
        
        await MainActor.run {
            isSyncing = true
            syncError = nil
        }
        
        do {
            // Fetch changes from CloudKit
            let changes = try await fetchChanges(since: force ? nil : lastSyncDate)
            
            // Apply changes to local storage
            try await applyChanges(changes)
            
            // Push local changes to CloudKit
            try await pushLocalChanges()
            
            // Update last sync date
            await MainActor.run {
                lastSyncDate = Date()
                userDefaults.set(lastSyncDate, forKey: lastSyncKey)
                isSyncing = false
            }
            
        } catch {
            await MainActor.run {
                syncError = error
                isSyncing = false
                print("Font sync failed: \(error.localizedDescription)")
            }
        }
    }
    
    func sharePair(_ pair: FontPair, with user: CKShare.Participant) async throws -> CKShare {
        let record = try await createOrUpdateRecord(for: pair)
        let share = CKShare(rootRecord: record)
        share[CKShare.SystemFieldKey.title] = "\(pair.name) Font Pair"
        
        share.addParticipant(user)
        
        _ = try await database.modifyRecords(
            saving: [record, share],
            deleting: [],
            savePolicy: .changedKeys
        )
        
        return share
    }
    
    // MARK: - Private Methods
    
    private func checkAccountStatus() {
        container.accountStatus { [weak self] status, error in
            DispatchQueue.main.async {
                switch status {
                case .available:
                    self?.isCloudAvailable = true
                    // Trigger initial sync
                    Task { await self?.sync() }
                case .noAccount, .restricted, .temporarilyUnavailable, .couldNotDetermine:
                    self?.isCloudAvailable = false
                    self?.syncError = error ?? NSError(domain: "FontSyncError", code: -1, userInfo: [NSLocalizedDescriptionKey: "iCloud account not available"])
                @unknown default:
                    self?.isCloudAvailable = false
                }
            }
        }
    }
    
    private func setupObservers() {
        // Sync when app becomes active
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                Task { await self?.sync() }
            }
            .store(in: &cancellables)
        
        // Sync when network status changes
        NotificationCenter.default.publisher(for: .reachabilityChanged)
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                Task { await self?.sync() }
            }
            .store(in: &cancellables)
        
        // Load last sync date
        lastSyncDate = userDefaults.object(forKey: lastSyncKey) as? Date
    }
    
    // MARK: - CloudKit Operations
    
    private func fetchChanges(since lastSync: Date?) async throws -> [CKRecord] {
        let predicate: NSPredicate
        if let lastSync = lastSync {
            predicate = NSPredicate(format: "modificationDate > %@", lastSync as NSDate)
        } else {
            predicate = NSPredicate(value: true)
        }
        
        let query = CKQuery(recordType: fontPairRecordType, predicate: predicate)
        let (matchResults, _) = try await database.records(matching: query)
        
        return matchResults.compactMap { _, result in
            try? result.get()
        }
    }
    
    private func applyChanges(_ records: [CKRecord]) async throws {
        for record in records {
            if let pair = FontPair(from: record) {
                // Update or create local pair
                FontPairingManager.shared.savePair(pair)
            }
        }
    }
    
    private func pushLocalChanges() async throws {
        // Get all local pairs that need to be synced
        let localPairs = FontPairingManager.shared.savedPairs
        
        // Convert to records and save to CloudKit
        for pair in localPairs {
            _ = try await createOrUpdateRecord(for: pair)
        }
    }
    
    private func createOrUpdateRecord(for pair: FontPair) async throws -> CKRecord {
        let recordID = CKRecord.ID(recordName: pair.id.uuidString)
        
        let record: CKRecord
        do {
            record = try await database.record(for: recordID)
            // Update existing record
            pair.update(record: record)
        } catch {
            // Create new record
            record = CKRecord(recordType: fontPairRecordType, recordID: recordID)
            pair.update(record: record)
        }
        
        return try await database.save(record)
    }
}

// MARK: - Extensions

extension FontPair {
    init?(from record: CKRecord) {
        guard let primaryFont = record["primaryFont"] as? String,
              let secondaryFont = record["secondaryFont"] as? String,
              let name = record["name"] as? String,
              let description = record["description"] as? String else {
            return nil
        }
        
        self.init(
            primaryFont: primaryFont,
            secondaryFont: secondaryFont,
            name: name,
            description: description
        )
    }
    
    func update(record: CKRecord) {
        record["primaryFont"] = primaryFont
        record["secondaryFont"] = secondaryFont
        record["name"] = name
        record["description"] = description
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let fontSyncDidComplete = Notification.Name("fontSyncDidComplete")
    static let fontSyncDidFail = Notification.Name("fontSyncDidFail")
}
