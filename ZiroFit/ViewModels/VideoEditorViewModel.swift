import SwiftUI
import AVKit
import Photos
import Combine

@MainActor
class VideoEditorViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published var player: AVPlayer?
    @Published var isProcessing = false
    @Published var progress: Double = 0
    @Published var statusMessage = ""
    @Published var thumbnailImages: [UIImage?] = []
    @Published var duration: Double = 0
    @Published var isReadyToExport = false
    
    // Editing properties
    @Published var trimStart: Double = 0
    @Published var trimEnd: Double = 1.0
    @Published var selectedFilter: VideoFilter = .none
    @Published var filterIntensity: Float = 0.7
    @Published var volume: Float = 1.0
    @Published var isMuted = false
    @Published var playbackRate: Float = 1.0
    
    // Private properties
    private var videoURL: URL?
    private var originalVideoURL: URL?
    private var audioMix: AVAudioMix?
    private var videoComposition: AVVideoComposition?
    private var exportSession: AVAssetExportSession?
    private var cancellables = Set<AnyCancellable>()
    
    // Constants
    private let thumbnailCount = 10
    private let videoProcessor = VideoCompositor.shared
    
    // MARK: - Initialization
    
    init(videoURL: URL? = nil) {
        self.videoURL = videoURL
        self.originalVideoURL = videoURL
        
        // Observe trim changes
        $trimStart
            .combineLatest($trimEnd)
            .dropFirst()
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateTrim()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    func loadVideo(from url: URL? = nil) {
        if let url = url {
            videoURL = url
            originalVideoURL = url
        }
        
        guard let videoURL = videoURL else { return }
        
        // Create player item
        let asset = AVURLAsset(url: videoURL)
        let playerItem = AVPlayerItem(asset: asset)
        
        // Update player
        player = AVPlayer(playerItem: playerItem)
        player?.volume = isMuted ? 0 : volume
        player?.play()
        
        // Load video properties
        Task {
            await loadVideoProperties()
            await generateThumbnails()
            isReadyToExport = true
        }
    }
    
    func cancel() {
        exportSession?.cancelExport()
        isProcessing = false
    }
    
    // MARK: - Video Editing
    
    func trimVideo(start: Double, end: Double) {
        guard let originalURL = originalVideoURL else { return }
        
        isProcessing = true
        statusMessage = "Trimming video..."
        
        Task {
            do {
                let asset = AVURLAsset(url: originalURL)
                let duration = try await asset.load(.duration).seconds
                let startTime = CMTime(seconds: duration * start, preferredTimescale: 600)
                let endTime = CMTime(seconds: duration * end, preferredTimescale: 600)
                
                // Create output URL
                let outputURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("mp4")
                
                // Trim the video
                let trimmedURL = try await VideoTrimmer.shared.trimVideo(
                    sourceURL: originalURL,
                    startTime: startTime,
                    endTime: endTime,
                    quality: .high,
                    outputURL: outputURL
                )
                
                // Update video URL and reload
                self.videoURL = trimmedURL
                await MainActor.run {
                    self.loadVideo()
                    self.isProcessing = false
                }
                
            } catch {
                await handleError(error)
            }
        }
    }
    
    func applyFilter(_ filter: VideoFilter, intensity: Float) {
        guard let videoURL = videoURL else { return }
        
        isProcessing = true
        statusMessage = "Applying filter..."
        
        Task {
            do {
                let outputURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("mp4")
                
                // Apply filter
                let filteredURL = try await videoProcessor.applyFilter(
                    to: videoURL,
                    filter: filter,
                    intensity: intensity,
                    quality: .high
                )
                
                // Update video URL and reload
                self.videoURL = filteredURL
                await MainActor.run {
                    self.loadVideo()
                    self.isProcessing = false
                }
                
            } catch {
                await handleError(error)
            }
        }
    }
    
    func adjustVolume(_ volume: Float) {
        self.volume = volume
        player?.volume = isMuted ? 0 : volume
    }
    
    func toggleMute() {
        isMuted.toggle()
        player?.volume = isMuted ? 0 : volume
    }
    
    func adjustSpeed(_ speed: Float) {
        guard let videoURL = videoURL else { return }
        
        isProcessing = true
        statusMessage = "Adjusting speed..."
        
        Task {
            do {
                let outputURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("mp4")
                
                // Create operation for speed adjustment
                let operation = VideoOperation.adjustSpeed(speed)
                
                // Process video
                let results = try await videoProcessor.processBatch(
                    [videoURL],
                    operations: [operation],
                    quality: .high
                ) { [weak self] progress in
                    self?.updateProgress(progress)
                }
                
                if let resultURL = results[videoURL] {
                    // Update video URL and reload
                    self.videoURL = resultURL
                    await MainActor.run {
                        self.loadVideo()
                        self.isProcessing = false
                    }
                }
                
            } catch {
                await handleError(error)
            }
        }
    }
    
    func exportVideo() async throws -> URL {
        guard let videoURL = videoURL else {
            throw NSError(domain: "VideoEditor", code: -1, userInfo: [NSLocalizedDescriptionKey: "No video to export"])
        }
        
        isProcessing = true
        statusMessage = "Exporting video..."
        
        // If no edits were made, return the original URL
        if videoURL == originalVideoURL && selectedFilter == .none && playbackRate == 1.0 {
            isProcessing = false
            return videoURL
        }
        
        // Create output URL
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("export_\(Int(Date().timeIntervalSince1970))")
            .appendingPathExtension("mp4")
        
        // Remove existing file if it exists
        try? FileManager.default.removeItem(at: outputURL)
        
        // Create export session
        let asset = AVURLAsset(url: videoURL)
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            throw NSError(domain: "VideoEditor", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to create export session"])
        }
        
        // Configure export session
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true
        
        // Apply video composition if needed
        if let videoComposition = videoComposition {
            exportSession.videoComposition = videoComposition
        }
        
        // Apply audio mix if needed
        if let audioMix = audioMix {
            exportSession.audioMix = audioMix
        }
        
        // Export the video
        return try await withCheckedThrowingContinuation { continuation in
            exportSession.exportAsynchronously {
                switch exportSession.status {
                case .completed:
                    if let error = exportSession.error {
                        continuation.resume(throwing: error)
                    } else if FileManager.default.fileExists(atPath: outputURL.path) {
                        continuation.resume(returning: outputURL)
                    } else {
                        continuation.resume(throwing: NSError(domain: "VideoEditor", code: -3, userInfo: [NSLocalizedDescriptionKey: "Export failed: File not found"]))
                    }
                    
                case .failed:
                    continuation.resume(throwing: exportSession.error ?? NSError(domain: "VideoEditor", code: -4, userInfo: [NSLocalizedDescriptionKey: "Export failed"]))
                    
                case .cancelled:
                    continuation.resume(throwing: NSError(domain: "VideoEditor", code: -5, userInfo: [NSLocalizedDescriptionKey: "Export cancelled"]))
                    
                default:
                    continuation.resume(throwing: NSError(domain: "VideoEditor", code: -6, userInfo: [NSLocalizedDescriptionKey: "Export failed with unknown error"]))
                }
                
                DispatchQueue.main.async {
                    self.isProcessing = false
                }
            }
            
            // Update progress
            let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
            var progressObserver: NSKeyValueObservation?
            
            progressObserver = exportSession.observe(\.progress) { session, _ in
                DispatchQueue.main.async {
                    self.progress = Double(session.progress)
                }
            }
            
            // Clean up
            timer.sink { _ in
                if exportSession.status != .exporting {
                    progressObserver?.invalidate()
                    timer.upstream.connect().cancel()
                }
            }
            .store(in: &self.cancellables)
        }
    }
    
    // MARK: - Private Methods
    
    private func loadVideoProperties() async {
        guard let videoURL = videoURL else { return }
        
        do {
            let asset = AVURLAsset(url: videoURL)
            let duration = try await asset.load(.duration).seconds
            
            await MainActor.run {
                self.duration = duration
            }
            
        } catch {
            await handleError(error)
        }
    }
    
    private func generateThumbnails() async {
        guard let videoURL = videoURL else { return }
        
        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        
        do {
            let duration = try await asset.load(.duration).seconds
            var times: [NSValue] = []
            
            // Generate thumbnail times
            for i in 0..<thumbnailCount {
                let time = CMTime(seconds: duration * Double(i) / Double(thumbnailCount - 1), preferredTimescale: 600)
                times.append(NSValue(time: time))
            }
            
            // Generate thumbnails
            var thumbnails: [UIImage?] = Array(repeating: nil, count: thumbnailCount)
            
            for (index, time) in times.enumerated() {
                let cgImage = try generator.copyCGImage(at: time.timeValue, actualTime: nil)
                thumbnails[index] = UIImage(cgImage: cgImage)
                
                // Update progress
                let progress = Double(index + 1) / Double(thumbnailCount)
                await MainActor.run {
                    self.progress = progress
                }
            }
            
            await MainActor.run {
                self.thumbnailImages = thumbnails
            }
            
        } catch {
            await handleError(error)
        }
    }
    
    private func updateTrim() {
        guard let player = player else { return }
        
        Task {
            let asset = AVURLAsset(url: videoURL!)
            let duration = try await asset.load(.duration).seconds
            let startTime = CMTime(seconds: duration * trimStart, preferredTimescale: 600)
            
            await MainActor.run {
                player.seek(to: startTime, toleranceBefore: .zero, toleranceAfter: .zero)
            }
        }
    }
    
    private func updateProgress(_ progress: BatchProgress) {
        Task { @MainActor in
            self.progress = progress.progress
            self.statusMessage = progress.status
        }
    }
    
    private func handleError(_ error: Error) async {
        await MainActor.run {
            self.statusMessage = "Error: \(error.localizedDescription)"
            self.isProcessing = false
        }
    }
}

// MARK: - Supporting Types

enum VideoFilter: String, CaseIterable, Identifiable {
    case none = "None"
    case sepia = "Sepia"
    case vignette = "Vignette"
    case bloom = "Bloom"
    case pixellate = "Pixellate"
    
    var id: String { self.rawValue }
    
    var ciFilterName: String? {
        switch self {
        case .sepia: return "CISepiaTone"
        case .vignette: return "CIVignette"
        case .bloom: return "CIBloom"
        case .pixellate: return "CIPixellate"
        case .none: return nil
        }
    }
}
