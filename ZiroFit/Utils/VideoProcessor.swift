import AVFoundation
import UIKit
import OSLog
import Combine

@MainActor
class VideoProcessor {
    static let shared = VideoProcessor()
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "VideoProcessor")
    
    private let processingQueue = DispatchQueue(
        label: "com.zirofit.videoProcessor.queue",
        qos: .userInitiated,
        attributes: .concurrent
    )
    
    private let fileManager = FileManager.default
    private var exportSessions: [URL: AVAssetExportSession] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - Compression
    
    func compressVideo(
        _ videoURL: URL,
        quality: VideoQuality = .medium,
        completion: @escaping (Result<URL, Error>) -> Void
    ) -> Progress {
        let progress = Progress(totalUnitCount: 100)
        
        Task {
            do {
                let asset = AVURLAsset(url: videoURL)
                let outputURL = try createTemporaryVideoURL()
                
                // Get video track
                guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
                    throw VideoProcessingError.noVideoTrack
                }
                
                // Create export session
                guard let exportSession = AVAssetExportSession(
                    asset: asset,
                    presetName: quality.presetName
                ) else {
                    throw VideoProcessingError.exportSessionCreationFailed
                }
                
                // Configure export session
                exportSession.outputURL = outputURL
                exportSession.outputFileType = .mp4
                exportSession.shouldOptimizeForNetworkUse = true
                exportSession.videoComposition = createVideoComposition(
                    for: asset,
                    quality: quality
                )
                
                // Set video bitrate and other settings
                let videoSettings: [String: Any] = [
                    AVVideoCodecKey: AVVideoCodecType.h264,
                    AVVideoWidthKey: quality.resolution.width,
                    AVVideoHeightKey: quality.resolution.height,
                    AVVideoCompressionPropertiesKey: [
                        AVVideoAverageBitRateKey: quality.bitrate,
                        AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                        AVVideoH264EntropyModeKey: AVVideoH264EntropyModeCABAC,
                        AVVideoExpectedSourceFrameRateKey: quality.fps,
                        AVVideoMaxKeyFrameIntervalKey: quality.fps * 10, // Keyframe every 10 seconds
                    ] as [String: Any]
                ]
                
                let audioSettings: [String: Any] = [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVNumberOfChannelsKey: 2,
                    AVSampleRateKey: 44100,
                    AVEncoderBitRateKey: 128000
                ]
                
                exportSession.videoSettings = videoSettings
                exportSession.audioMix = nil
                exportSession.audioTimePitchAlgorithm = .timeDomain
                
                // Set audio settings if audio track exists
                if try await !asset.loadTracks(withMediaType: .audio).isEmpty {
                    exportSession.audioSettings = audioSettings
                }
                
                // Store the session
                await MainActor.run {
                    self.exportSessions[outputURL] = exportSession
                }
                
                // Start export
                await withCheckedContinuation { continuation in
                    exportSession.exportAsynchronously {
                        Task { @MainActor in
                            defer {
                                self.exportSessions.removeValue(forKey: outputURL)
                                continuation.resume()
                            }
                            
                            if let error = exportSession.error {
                                completion(.failure(error))
                                return
                            }
                            
                            guard exportSession.status == .completed else {
                                completion(.failure(VideoProcessingError.exportFailed(exportSession.error)))
                                return
                            }
                            
                            completion(.success(outputURL))
                        }
                    }
                }
                
                // Update progress
                Timer.publish(every: 0.1, on: .main, in: .common)
                    .autoconnect()
                    .sink { [weak self] _ in
                        guard let self = self else { return }
                        let progressValue = exportSession.progress * 100
                        progress.completedUnitCount = Int64(progressValue)
                        
                        if progress.isFinished || progress.isCancelled {
                            self.cancellables.removeAll()
                        }
                    }
                    .store(in: &cancellables)
                
            } catch {
                await MainActor.run {
                    completion(.failure(error))
                }
            }
        }
        
        return progress
    }
    
    // MARK: - Thumbnail Generation
    
    func generateThumbnail(
        from videoURL: URL,
        at time: CMTime = .zero,
        maximumSize: CGSize = CGSize(width: 300, height: 300)
    ) async throws -> UIImage {
        let asset = AVURLAsset(url: videoURL)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.maximumSize = maximumSize
        imageGenerator.requestedTimeToleranceAfter = .zero
        imageGenerator.requestedTimeToleranceBefore = .zero
        
        do {
            let cgImage = try await imageGenerator.image(at: time).image
            return UIImage(cgImage: cgImage)
        } catch {
            logger.error("Failed to generate thumbnail: \(error.localizedDescription)")
            throw VideoProcessingError.thumbnailGenerationFailed
        }
    }
    
    // MARK: - Helper Methods
    
    private func createVideoComposition(
        for asset: AVAsset,
        quality: VideoQuality
    ) -> AVMutableVideoComposition? {
        guard let videoTrack = try? await asset.loadTracks(withMediaType: .video).first else {
            return nil
        }
        
        let composition = AVMutableVideoComposition()
        let trackSize = videoTrack.naturalSize
        let targetSize = quality.resolution
        
        // Calculate the aspect ratio
        let scale = min(
            targetSize.width / trackSize.width,
            targetSize.height / trackSize.height
        )
        
        let scaledSize = CGSize(
            width: trackSize.width * scale,
            height: trackSize.height * scale
        )
        
        // Center the video
        let x = (targetSize.width - scaledSize.width) / 2.0
        let y = (targetSize.height - scaledSize.height) / 2.0
        let transform = CGAffineTransform(translationX: x, y: y)
            .scaledBy(x: scale, y: scale)
        
        // Create composition instructions
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(
            start: .zero,
            duration: try? await asset.load(.duration) ?? .zero
        )
        
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
        layerInstruction.setTransform(transform, at: .zero)
        
        instruction.layerInstructions = [layerInstruction]
        composition.instructions = [instruction]
        composition.renderSize = targetSize
        composition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(quality.fps))
        
        return composition
    }
    
    private func createTemporaryVideoURL() throws -> URL {
        let tempDir = fileManager.temporaryDirectory
        let filename = UUID().uuidString + ".mp4"
        return tempDir.appendingPathComponent(filename)
    }
    
    // MARK: - Cancellation
    
    func cancelProcessing(for url: URL) {
        Task {
            if let session = await exportSessions[url] {
                session.cancelExport()
                await MainActor.run {
                    exportSessions.removeValue(forKey: url)
                }
            }
        }
    }
    
    func cancelAllProcessing() {
        Task {
            let sessions = await exportSessions
            for (url, session) in sessions {
                session.cancelExport()
                await MainActor.run {
                    exportSessions.removeValue(forKey: url)
                }
            }
            cancellables.removeAll()
        }
    }
}

// MARK: - Video Quality

enum VideoQuality {
    case low       // For thumbnails and previews
    case medium    // For in-app playback
    case high      // For sharing or high-quality export
    
    var presetName: String {
        switch self {
        case .low: return AVAssetExportPresetLowQuality
        case .medium: return AVAssetExportPresetMediumQuality
        case .high: return AVAssetExportPresetHighestQuality
        }
    }
    
    var resolution: CGSize {
        switch self {
        case .low: return CGSize(width: 480, height: 360)
        case .medium: return CGSize(width: 1280, height: 720)
        case .high: return CGSize(width: 1920, height: 1080)
        }
    }
    
    var bitrate: Int {
        switch self {
        case .low: return 1_000_000      // 1 Mbps
        case .medium: return 2_500_000   // 2.5 Mbps
        case .high: return 5_000_000     // 5 Mbps
        }
    }
    
    var fps: Int {
        switch self {
        case .low: return 24
        case .medium: return 30
        case .high: return 60
        }
    }
}

// MARK: - Errors

enum VideoProcessingError: LocalizedError {
    case noVideoTrack
    case exportSessionCreationFailed
    case exportFailed(Error?)
    case thumbnailGenerationFailed
    case invalidVideoURL
    
    var errorDescription: String? {
        switch self {
        case .noVideoTrack:
            return "No video track found in the media file."
        case .exportSessionCreationFailed:
            return "Failed to create video export session."
        case .exportFailed(let error):
            return "Video export failed: \(error?.localizedDescription ?? "Unknown error")"
        case .thumbnailGenerationFailed:
            return "Failed to generate video thumbnail."
        case .invalidVideoURL:
            return "The provided video URL is invalid."
        }
    }
}

// MARK: - Video Thumbnail View

struct VideoThumbnailView: View {
    let videoURL: URL
    let placeholder: Image
    @State private var thumbnail: UIImage?
    @State private var isLoading = true
    @State private var error: Error?
    
    var body: some View {
        Group {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFit()
            } else if isLoading {
                ZStack {
                    placeholder
                        .resizable()
                        .scaledToFit()
                        .opacity(0.3)
                    
                    ProgressView()
                }
            } else if let error = error {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.red)
                    Text("Failed to load thumbnail")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .task {
            await loadThumbnail()
        }
    }
    
    private func loadThumbnail() async {
        do {
            // Try to load from cache first
            if let cachedThumbnail = await ImageCache.shared.image(for: videoURL) {
                thumbnail = cachedThumbnail
                isLoading = false
                return
            }
            
            // Generate and cache the thumbnail
            let thumbnail = try await VideoProcessor.shared.generateThumbnail(from: videoURL)
            
            // Cache the thumbnail
            await ImageCache.shared.setImage(thumbnail, for: videoURL)
            
            // Update the UI on the main thread
            await MainActor.run {
                self.thumbnail = thumbnail
                self.isLoading = false
            }
            
        } catch {
            await MainActor.run {
                self.error = error
                self.isLoading = false
            }
        }
    }
}
