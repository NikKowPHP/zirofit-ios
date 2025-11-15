import Foundation
import UIKit
import OSLog

enum MediaType: String {
    case image
    case video
}

struct CachedMedia {
    let url: URL
    let type: MediaType
    let lastAccessed: Date
    let size: Int64
}

@MainActor
class MediaCache {
    static let shared = MediaCache()
    
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let maxCacheSize: Int64 = 100 * 1024 * 1024 // 100MB
    private var currentCacheSize: Int64 = 0
    private var cacheIndex: [String: CachedMedia] = [:] // URL string -> CachedMedia
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "MediaCache")
    
    private init() {
        // Create cache directory if it doesn't exist
        let directories = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        cacheDirectory = directories[0].appendingPathComponent("MediaCache", isDirectory: true)
        
        do {
            try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            try loadCacheIndex()
            cleanupOldFiles()
        } catch {
            logger.error("Failed to initialize MediaCache: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Public Methods
    
    func store(data: Data, forKey key: String, type: MediaType) throws -> URL {
        let fileURL = cacheDirectory.appendingPathComponent("\(key).\(type.rawValue)")
        try data.write(to: fileURL, options: .atomic)
        
        let fileSize = try fileManager.attributesOfItem(atPath: fileURL.path)[.size] as? Int64 ?? 0
        let cachedMedia = CachedMedia(url: fileURL, type: type, lastAccessed: Date(), size: fileSize)
        
        await MainActor.run {
            cacheIndex[key] = cachedMedia
            currentCacheSize += fileSize
        }
        
        try saveCacheIndex()
        return fileURL
    }
    
    func retrieve(from urlString: String) -> (data: Data, type: MediaType)? {
        guard let cachedMedia = cacheIndex[urlString] else { return nil }
        
        do {
            let data = try Data(contentsOf: cachedMedia.url)
            
            // Update last accessed time
            let updatedMedia = CachedMedia(
                url: cachedMedia.url,
                type: cachedMedia.type,
                lastAccessed: Date(),
                size: cachedMedia.size
            )
            
            await MainActor.run {
                cacheIndex[urlString] = updatedMedia
            }
            
            return (data, cachedMedia.type)
        } catch {
            logger.error("Failed to retrieve cached media: \(error.localizedDescription)")
            return nil
        }
    }
    
    func hasCachedMedia(for urlString: String) -> Bool {
        return cacheIndex[urlString] != nil
    }
    
    func getCachedURL(for urlString: String) -> URL? {
        return cacheIndex[urlString]?.url
    }
    
    func clearCache() async throws {
        try fileManager.removeItem(at: cacheDirectory)
        try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        
        await MainActor.run {
            cacheIndex.removeAll()
            currentCacheSize = 0
        }
        
        try saveCacheIndex()
    }
    
    // MARK: - Private Methods
    
    private func loadCacheIndex() throws {
        let indexURL = cacheDirectory.appendingPathComponent("cache_index.plist")
        
        guard fileManager.fileExists(atPath: indexURL.path) else {
            return
        }
        
        let data = try Data(contentsOf: indexURL)
        let decoder = PropertyListDecoder()
        let cachedItems = try decoder.decode([String: CachedMedia].self, from: data)
        
        // Calculate total cache size
        let totalSize = cachedItems.values.reduce(0) { $0 + $1.size }
        
        await MainActor.run {
            cacheIndex = cachedItems
            currentCacheSize = totalSize
        }
    }
    
    private func saveCacheIndex() throws {
        let indexURL = cacheDirectory.appendingPathComponent("cache_index.plist")
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        
        let data = try encoder.encode(cacheIndex)
        try data.write(to: indexURL, options: .atomic)
    }
    
    private func cleanupOldFiles() {
        Task(priority: .background) {
            // Sort files by last accessed date (oldest first)
            let sortedFiles = cacheIndex.sorted { $0.value.lastAccessed < $1.value.lastAccessed }
            
            for (urlString, cachedMedia) in sortedFiles {
                // Stop if we're under the max cache size
                if currentCacheSize <= maxCacheSize {
                    break
                }
                
                // Remove the file
                do {
                    try fileManager.removeItem(at: cachedMedia.url)
                    
                    await MainActor.run {
                        cacheIndex.removeValue(forKey: urlString)
                        currentCacheSize -= cachedMedia.size
                    }
                } catch {
                    logger.error("Failed to remove cached file: \(error.localizedDescription)")
                }
            }
            
            // Save the updated cache index
            try? saveCacheIndex()
        }
    }
}

// MARK: - CachedMedia Codable

extension CachedMedia: Codable {
    enum CodingKeys: String, CodingKey {
        case url
        case type
        case lastAccessed
        case size
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        let urlString = try container.decode(String.self, forKey: .url)
        guard let url = URL(string: urlString) else {
            throw DecodingError.dataCorruptedError(
                forKey: .url,
                in: container,
                debugDescription: "Invalid URL string"
            )
        }
        
        self.url = url
        self.type = try container.decode(MediaType.self, forKey: .type)
        self.lastAccessed = try container.decode(Date.self, forKey: .lastAccessed)
        self.size = try container.decode(Int64.self, forKey: .size)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(url.absoluteString, forKey: .url)
        try container.encode(type, forKey: .type)
        try container.encode(lastAccessed, forKey: .lastAccessed)
        try container.encode(size, forKey: .size)
    }
}

// MARK: - MediaType Codable

extension MediaType: Codable {}

// MARK: - MediaCache Extension for Image/Video

extension MediaCache {
    func storeImage(_ image: UIImage, forKey key: String) throws -> URL {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "MediaCache", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to convert image to JPEG"])
        }
        return try store(data: imageData, forKey: key, type: .image)
    }
    
    func retrieveImage(from urlString: String) -> UIImage? {
        guard let result = retrieve(from: urlString), result.type == .image else {
            return nil
        }
        return UIImage(data: result.data)
    }
    
    func storeVideo(from sourceURL: URL, forKey key: String) throws -> URL {
        let data = try Data(contentsOf: sourceURL)
        return try store(data: data, forKey: key, type: .video)
    }
    
    func getVideoURL(from urlString: String) -> URL? {
        return getCachedURL(for: urlString)
    }
}
