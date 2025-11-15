import Foundation
import UIKit
import AVFoundation
import OSLog
import Combine
import SwiftUI

enum MediaServiceError: Error {
    case invalidImageData
    case uploadFailed(Error)
    case invalidURL
    case fileNotFound
}

@MainActor
class MediaService {
    static let shared = MediaService()
    
    private let baseURL = "https://your-api-url.com/media" // Replace with your actual API URL
    private let fileManager = FileManager.default
    private let session: URLSession
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - Upload Methods
    
    func uploadImage(_ image: UIImage, named fileName: String = "\(UUID().uuidString).jpg") async throws -> String {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw MediaServiceError.invalidImageData
        }
        
        let boundary = UUID().uuidString
        var request = try createUploadRequest(fileName: fileName, mimeType: "image/jpeg", boundary: boundary)
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        return try await upload(request: request, body: body)
    }
    
    func uploadVideo(at url: URL, named fileName: String = "\(UUID().uuidString).mov") async throws -> String {
        guard fileManager.fileExists(atPath: url.path) else {
            throw MediaServiceError.fileNotFound
        }
        
        let boundary = UUID().uuidString
        var request = try createUploadRequest(fileName: fileName, mimeType: "video/quicktime", boundary: boundary)
        
        let videoData = try Data(contentsOf: url)
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: video/quicktime\r\n\r\n".data(using: .utf8)!)
        body.append(videoData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        return try await upload(request: request, body: body)
    }
    
    // MARK: - Download Methods
    
    func downloadImage(from urlString: String) async throws -> UIImage {
        guard let url = URL(string: urlString) else {
            throw MediaServiceError.invalidURL
        }
        
        let (data, _) = try await session.data(from: url)
        
        guard let image = UIImage(data: data) else {
            throw MediaServiceError.invalidImageData
        }
        
        return image
    }
    
    func downloadVideo(from urlString: String) async throws -> URL {
        guard let url = URL(string: urlString) else {
            throw MediaServiceError.invalidURL
        }
        
        let (tempURL, _) = try await session.download(from: url)
        let documentsURL = try fileManager.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let destinationURL = documentsURL.appendingPathComponent("videos/\(UUID().uuidString).mov")
        
        try? fileManager.createDirectory(at: documentsURL.appendingPathComponent("videos"), withIntermediateDirectories: true)
        try? fileManager.removeItem(at: destinationURL)
        try fileManager.moveItem(at: tempURL, to: destinationURL)
        
        return destinationURL
    }
    
    // MARK: - Private Methods
    
    private func createUploadRequest(fileName: String, mimeType: String, boundary: String) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/upload") else {
            throw MediaServiceError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        // Add authentication token if needed
        // request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        
        return request
    }
    
    private func upload(request: URLRequest, body: Data) async throws -> String {
        var request = request
        request.setValue("\(body.count)", forHTTPHeaderField: "Content-Length")
        
        let (data, response) = try await session.upload(for: request, from: body)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw MediaServiceError.uploadFailed(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Upload failed"]))
        }
        
        // Parse the response to get the file URL
        // This depends on your API response format
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let fileURL = json["url"] as? String {
            return fileURL
        }
        
        throw MediaServiceError.uploadFailed(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"]))
    }
}

// MARK: - Mock Implementation for Preview/Testing

extension MediaService {
    static var mock: MediaService {
        let service = MediaService()
        // Configure mock behavior here if needed
        return service
    }
}
