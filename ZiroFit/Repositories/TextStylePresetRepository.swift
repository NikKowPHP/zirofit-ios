import Foundation
import Combine
import WatermelonDB

protocol TextStylePresetRepositoryProtocol {
    func fetchAll() async throws -> [TextStylePreset]
    func fetch(id: String) async throws -> TextStylePreset?
    func save(_ preset: inout TextStylePreset) async throws
    func delete(id: String) async throws
    func observeChanges() -> AnyPublisher<[TextStylePreset], Error>
}

final class TextStylePresetRepository: TextStylePresetRepositoryProtocol {
    private let database: Database
    private let syncService: SyncServiceProtocol
    
    init(database: Database = .shared, syncService: SyncServiceProtocol = SyncService.shared) {
        self.database = database
        self.syncService = syncService
    }
    
    // MARK: - Public Methods
    
    func fetchAll() async throws -> [TextStylePreset] {
        return try await database.read { db in
            try TextStylePreset
                .order(Column("updatedAt").desc)
                .fetchAll(db)
        }
    }
    
    func fetch(id: String) async throws -> TextStylePreset? {
        return try await database.read { db in
            try TextStylePreset.fetchOne(db, key: id)
        }
    }
    
    func save(_ preset: inout TextStylePreset) async throws {
        if preset._id.isEmpty {
            preset._id = UUID().uuidString
            preset.createdAt = Date().timeIntervalSince1970
        }
        
        preset.updatedAt = Date().timeIntervalSince1970
        
        try await database.write { db in
            try preset.save(db)
        }
        
        // Trigger sync
        await syncService.sync()
    }
    
    func delete(id: String) async throws {
        try await database.write { db in
            try TextStylePreset.deleteOne(db, key: id)
        }
        
        // Trigger sync
        await syncService.sync()
    }
    
    func observeChanges() -> AnyPublisher<[TextStylePreset], Error> {
        return ValueObservation
            .tracking { db in
                try TextStylePreset
                    .order(Column("updatedAt").desc)
                    .fetchAll(db)
            }
            .publisher(in: database)
            .eraseToAnyPublisher()
    }
}

// MARK: - Preview Support

#if DEBUG
final class MockTextStylePresetRepository: TextStylePresetRepositoryProtocol {
    var presets: [TextStylePreset] = []
    private let subject = PassthroughSubject<[TextStylePreset], Error>()
    
    func fetchAll() async throws -> [TextStylePreset] {
        return presets
    }
    
    func fetch(id: String) async throws -> TextStylePreset? {
        return presets.first { $0.id == id }
    }
    
    func save(_ preset: inout TextStylePreset) async throws {
        if let index = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[index] = preset
        } else {
            presets.append(preset)
        }
        subject.send(presets)
    }
    
    func delete(id: String) async throws {
        presets.removeAll { $0.id == id }
        subject.send(presets)
    }
    
    func observeChanges() -> AnyPublisher<[TextStylePreset], Error> {
        return subject.eraseToAnyPublisher()
    }
}
#endif
