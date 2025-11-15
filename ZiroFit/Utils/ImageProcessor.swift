import UIKit
import ImageIO
import os.log

@MainActor
class ImageProcessor {
    static let shared = ImageProcessor()
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "ImageProcessor")
    
    private let compressionQueue = DispatchQueue(
        label: "com.zirofit.imageProcessor.compressionQueue",
        qos: .userInitiated
    )
    
    private let processingQueue = DispatchQueue(
        label: "com.zirofit.imageProcessor.processingQueue",
        qos: .userInitiated,
        attributes: .concurrent
    )
    
    private init() {}
    
    // MARK: - Progressive Loading
    
    func loadImageProgressively(
        from url: URL,
        progress: @escaping (UIImage?) -> Void,
        completion: @escaping (Result<UIImage, Error>) -> Void
    ) -> Progress {
        let progress = Progress(totalUnitCount: 100)
        
        Task {
            do {
                let request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad)
                let (data, _) = try await URLSession.shared.data(for: request)
                
                // Create image source
                guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
                    throw NSError(domain: "ImageProcessor", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create image source"])
                }
                
                // Get the total number of frames
                let count = CGImageSourceGetCount(source)
                
                // Create progressively better quality images
                for i in 0..<count {
                    // Check if task was cancelled
                    if progress.isCancelled { return }
                    
                    // Create thumbnail options
                    let options: [CFString: Any] = [
                        kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 1000,
                        kCGImageSourceShouldCacheImmediately: false
                    ]
                    
                    // Create thumbnail
                    if let cgImage = CGImageSourceCreateThumbnailAtIndex(source, i, options as CFDictionary) {
                        let image = UIImage(cgImage: cgImage)
                        
                        // Update progress
                        progress.completedUnitCount = Int64((Double(i + 1) / Double(count)) * 100)
                        
                        // Update UI on main thread
                        await MainActor.run {
                            progress(image)
                        }
                    }
                    
                    // Small delay to see the progressive loading effect
                    try await Task.sleep(nanoseconds: 100_000_000) // 100ms
                }
                
                // Final image with full quality
                if let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) {
                    let finalImage = UIImage(cgImage: cgImage)
                    await MainActor.run {
                        completion(.success(finalImage))
                    }
                } else {
                    throw NSError(domain: "ImageProcessor", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to create final image"])
                }
                
            } catch {
                await MainActor.run {
                    completion(.failure(error))
                }
            }
        }
        
        return progress
    }
    
    // MARK: - Compression
    
    func compressImage(
        _ image: UIImage,
        quality: ImageQuality = .medium,
        maxFileSize: Int? = nil
    ) async -> Data? {
        return await withCheckedContinuation { continuation in
            compressionQueue.async {
                let result = self.syncCompressImage(
                    image,
                    quality: quality,
                    maxFileSize: maxFileSize
                )
                continuation.resume(returning: result)
            }
        }
    }
    
    private func syncCompressImage(
        _ image: UIImage,
        quality: ImageQuality,
        maxFileSize: Int?
    ) -> Data? {
        let maxSize = quality.maxDimension
        let compressionQuality = quality.compressionQuality
        
        // Resize the image if needed
        let resizedImage = image.resized(maxDimension: maxSize)
        
        // Initial compression
        var compression: CGFloat = compressionQuality
        var imageData = resizedImage.jpegData(compressionQuality: compression)
        
        // If no max file size is specified, return the compressed image
        guard let maxBytes = maxFileSize, let data = imageData else {
            return imageData
        }
        
        // If the image is already smaller than max size, return it
        if data.count <= maxBytes {
            return data
        }
        
        // Binary search for the best compression ratio
        var minCompression: CGFloat = 0.0
        var maxCompression: CGFloat = 1.0
        
        for _ in 0..<6 { // 6 iterations should be enough
            compression = (maxCompression + minCompression) / 2.0
            imageData = resizedImage.jpegData(compressionQuality: compression)
            
            guard let currentData = imageData else { break }
            
            if currentData.count < maxBytes {
                minCompression = compression
            } else if currentData.count > maxBytes {
                maxCompression = compression
            } else {
                break
            }
        }
        
        return imageData
    }
}

// MARK: - Image Quality

enum ImageQuality {
    case low       // For thumbnails
    case medium    // For list views
    case high      // For detail views
    
    var maxDimension: CGFloat {
        switch self {
        case .low: return 200
        case .medium: return 800
        case .high: return 2000
        }
    }
    
    var compressionQuality: CGFloat {
        switch self {
        case .low: return 0.5
        case .medium: return 0.7
        case .high: return 0.9
        }
    }
}

// MARK: - UIImage Extension

extension UIImage {
    func resized(maxDimension: CGFloat) -> UIImage {
        let size = self.size
        let widthRatio = maxDimension / size.width
        let heightRatio = maxDimension / size.height
        let ratio = min(widthRatio, heightRatio)
        
        // If the image is already smaller than the max dimension, return it as is
        guard ratio < 1.0 else { return self }
        
        let newSize = CGSize(
            width: size.width * ratio,
            height: size.height * ratio
        )
        
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    
    func compressedData(quality: ImageQuality = .medium, maxFileSize: Int? = nil) async -> Data? {
        return await ImageProcessor.shared.compressImage(
            self,
            quality: quality,
            maxFileSize: maxFileSize
        )
    }
}

// MARK: - AsyncImage with Progress

struct ProgressiveAsyncImage: View {
    let url: URL
    let placeholder: Image
    
    @State private var image: UIImage?
    @State private var isLoading = true
    @State private var error: Error?
    @State private var progress: Progress?
    @State private var task: Task<Void, Never>?
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else if isLoading {
                ZStack {
                    placeholder
                        .resizable()
                        .scaledToFit()
                        .opacity(0.3)
                    
                    if let progress = progress {
                        VStack {
                            ProgressView(progress)
                                .progressViewStyle(CircularProgressViewStyle())
                            
                            Text("\(Int(progress.fractionCompleted * 100))%")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        ProgressView()
                    }
                }
            } else if let error = error {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.red)
                    Text("Failed to load image")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .onAppear {
            loadImage()
        }
        .onDisappear {
            task?.cancel()
        }
    }
    
    private func loadImage() {
        task = Task {
            do {
                // Try to load from cache first
                if let cachedImage = await ImageCache.shared.image(for: url) {
                    if !Task.isCancelled {
                        await MainActor.run {
                            self.image = cachedImage
                            self.isLoading = false
                        }
                    }
                    return
                }
                
                // Load progressively
                let progress = ImageProcessor.shared.loadImageProgressively(
                    from: url,
                    progress: { image in
                        if let image = image, !Task.isCancelled {
                            Task { @MainActor in
                                self.image = image
                                // Cache the progressive image
                                await ImageCache.shared.setImage(image, for: url)
                            }
                        }
                    },
                    completion: { result in
                        Task { @MainActor in
                            switch result {
                            case .success(let image):
                                if !Task.isCancelled {
                                    self.image = image
                                    self.isLoading = false
                                    // Cache the final image
                                    await ImageCache.shared.setImage(image, for: url)
                                }
                            case .failure(let error):
                                if !Task.isCancelled {
                                    self.error = error
                                    self.isLoading = false
                                }
                            }
                        }
                    }
                )
                
                await MainActor.run {
                    self.progress = progress
                }
                
            } catch {
                if !Task.isCancelled {
                    await MainActor.run {
                        self.error = error
                        self.isLoading = false
                    }
                }
            }
        }
    }
}

// MARK: - Image Cache

actor ImageCache {
    static let shared = ImageCache()
    private var cache: [URL: UIImage] = [:]
    
    func image(for url: URL) -> UIImage? {
        return cache[url]
    }
    
    func setImage(_ image: UIImage, for url: URL) {
        cache[url] = image
    }
    
    func clear() {
        cache.removeAll()
    }
}
