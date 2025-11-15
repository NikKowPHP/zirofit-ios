import AVFoundation
import Combine
import OSLog

@MainActor
class BatchProcessor {
    static let shared = BatchProcessor()
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "BatchProcessor")
    
    private let videoCompositor = VideoCompositor.shared
    private let videoTrimmer = VideoTrimmer.shared
    private let fileManager = FileManager.default
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - Batch Processing
    
    func processVideos(
        _ videos: [URL],
        operations: [VideoOperation],
        outputDirectory: URL? = nil,
        quality: VideoQuality = .high,
        progress: @escaping (BatchProgress) -> Void
    ) async throws -> [URL: URL] {
        let outputDir = outputDirectory ?? fileManager.temporaryDirectory
        var results: [URL: URL] = [:]
        
        // Create output directory if it doesn't exist
        if !fileManager.fileExists(atPath: outputDir.path) {
            try fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)
        }
        
        // Process each video
        for (index, videoURL) in videos.enumerated() {
            let currentProgress = Float(index) / Float(videos.count)
            progress(BatchProgress(
                current: index + 1,
                total: videos.count,
                currentFile: videoURL.lastPathComponent,
                progress: currentProgress,
                status: "Processing video \(index + 1) of \(videos.count)"
            ))
            
            do {
                var processedURL = videoURL
                
                // Apply each operation in sequence
                for operation in operations {
                    processedURL = try await processOperation(
                        operation,
                        videoURL: processedURL,
                        outputDirectory: outputDir,
                        quality: quality
                    )
                }
                
                results[videoURL] = processedURL
                
            } catch {
                logger.error("Failed to process video \(videoURL.lastPathComponent): \(error.localizedDescription)")
                throw BatchError.processingFailed(video: videoURL, error: error)
            }
        }
        
        return results
    }
    
    // MARK: - Operation Processing
    
    private func processOperation(
        _ operation: VideoOperation,
        videoURL: URL,
        outputDirectory: URL,
        quality: VideoQuality
    ) async throws -> URL {
        let outputURL = outputDirectory.appendingPathComponent("\(UUID().uuidString).mp4")
        
        switch operation {
        case .trim(let startTime, let endTime):
            return try await videoTrimmer.trimVideo(
                sourceURL: videoURL,
                startTime: startTime,
                endTime: endTime,
                quality: quality
            )
            
        case .applyFilter(let filter, let intensity):
            return try await videoCompositor.applyFilter(
                to: videoURL,
                filter: filter,
                intensity: intensity,
                quality: quality
            )
            
        case .addAudioTrack(let audioURL, let volume):
            return try await addAudioTrack(
                to: videoURL,
                audioURL: audioURL,
                volume: volume,
                quality: quality
            )
            
        case .adjustSpeed(let speed):
            return try await adjustSpeed(
                of: videoURL,
                speed: speed,
                quality: quality
            )
            
        case .addWatermark(let image, let position, let size):
            return try await addWatermark(
                to: videoURL,
                image: image,
                position: position,
                size: size,
                quality: quality
            )
        }
    }
    
    // MARK: - Audio Operations
    
    private func addAudioTrack(
        to videoURL: URL,
        audioURL: URL,
        volume: Float,
        quality: VideoQuality
    ) async throws -> URL {
        let composition = AVMutableComposition()
        
        // Add video track
        let videoAsset = AVURLAsset(url: videoURL)
        guard let videoTrack = try await videoAsset.loadTracks(withMediaType: .video).first else {
            throw BatchError.noVideoTrack
        }
        
        let compositionVideoTrack = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        )
        
        try compositionVideoTrack?.insertTimeRange(
            CMTimeRange(start: .zero, duration: try await videoAsset.load(.duration)),
            of: videoTrack,
            at: .zero
        )
        
        // Add original audio track if exists
        if let originalAudioTrack = try await videoAsset.loadTracks(withMediaType: .audio).first {
            let compositionAudioTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
            
            try compositionAudioTrack?.insertTimeRange(
                CMTimeRange(start: .zero, duration: try await videoAsset.load(.duration)),
                of: originalAudioTrack,
                at: .zero
            )
        }
        
        // Add new audio track
        let audioAsset = AVURLAsset(url: audioURL)
        if let audioTrack = try await audioAsset.loadTracks(withMediaType: .audio).first {
            let compositionAudioTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
            
            try compositionAudioTrack?.insertTimeRange(
                CMTimeRange(start: .zero, duration: try await videoAsset.load(.duration)),
                of: audioTrack,
                at: .zero
            )
            
            // Set volume
            let audioMix = AVMutableAudioMix()
            let audioMixParams = AVMutableAudioMixInputParameters(track: compositionAudioTrack)
            audioMixParams.setVolume(volume, at: .zero)
            audioMix.inputParameters = [audioMixParams]
            
            // Export
            return try await exportComposition(
                composition,
                audioMix: audioMix,
                quality: quality
            )
        }
        
        throw BatchError.audioTrackNotFound
    }
    
    // MARK: - Speed Adjustment
    
    private func adjustSpeed(
        of videoURL: URL,
        speed: Float,
        quality: VideoQuality
    ) async throws -> URL {
        let asset = AVURLAsset(url: videoURL)
        let composition = AVMutableComposition()
        
        // Add video track
        if let videoTrack = try await asset.loadTracks(withMediaType: .video).first {
            let compositionVideoTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
            
            try compositionVideoTrack?.insertTimeRange(
                CMTimeRange(start: .zero, duration: try await asset.load(.duration)),
                of: videoTrack,
                at: .zero
            )
            
            // Adjust speed
            compositionVideoTrack?.scaleTimeRange(
                CMTimeRange(start: .zero, duration: try await asset.load(.duration)),
                toDuration: CMTimeMultiplyByFloat64(
                    try await asset.load(.duration),
                    multiplier: Float64(1.0 / speed)
                )
            )
        }
        
        // Add audio track with adjusted speed
        if let audioTrack = try await asset.loadTracks(withMediaType: .audio).first {
            let compositionAudioTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
            
            try compositionAudioTrack?.insertTimeRange(
                CMTimeRange(start: .zero, duration: try await asset.load(.duration)),
                of: audioTrack,
                at: .zero
            )
            
            // Adjust audio speed and pitch
            let audioMix = AVMutableAudioMix()
            let audioMixParams = AVMutableAudioMixInputParameters(track: compositionAudioTrack)
            audioMixParams.setRate(speed, at: .zero)
            audioMix.inputParameters = [audioMixParams]
            
            // Export
            return try await exportComposition(
                composition,
                audioMix: audioMix,
                quality: quality
            )
        }
        
        throw BatchError.noVideoTrack
    }
    
    // MARK: - Watermark
    
    private func addWatermark(
        to videoURL: URL,
        image: UIImage,
        position: WatermarkPosition,
        size: CGSize,
        quality: VideoQuality
    ) async throws -> URL {
        let asset = AVURLAsset(url: videoURL)
        let composition = AVMutableComposition()
        
        // Add video track
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
            throw BatchError.noVideoTrack
        }
        
        let compositionVideoTrack = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        )
        
        try compositionVideoTrack?.insertTimeRange(
            CMTimeRange(start: .zero, duration: try await asset.load(.duration)),
            of: videoTrack,
            at: .zero
        )
        
        // Add audio track if exists
        if let audioTrack = try await asset.loadTracks(withMediaType: .audio).first {
            let compositionAudioTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
            
            try compositionAudioTrack?.insertTimeRange(
                CMTimeRange(start: .zero, duration: try await asset.load(.duration)),
                of: audioTrack,
                at: .zero
            )
        }
        
        // Create video composition with watermark
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = quality.resolution
        videoComposition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(quality.fps))
        
        // Create watermark layer
        let watermarkLayer = CALayer()
        watermarkLayer.contents = image.cgImage
        
        // Calculate watermark frame
        let videoSize = try await videoTrack.load(.naturalSize)
        let aspectRatio = image.size.width / image.size.height
        let watermarkSize = CGSize(
            width: size.width * videoSize.width,
            height: (size.width * videoSize.width) / aspectRatio
        )
        
        var watermarkFrame = CGRect(origin: .zero, size: watermarkSize)
        
        // Position the watermark
        switch position {
        case .topLeft:
            watermarkFrame.origin = CGPoint(x: 20, y: 20)
        case .topRight:
            watermarkFrame.origin = CGPoint(
                x: videoSize.width - watermarkSize.width - 20,
                y: 20
            )
        case .bottomLeft:
            watermarkFrame.origin = CGPoint(
                x: 20,
                y: videoSize.height - watermarkSize.height - 20
            )
        case .bottomRight:
            watermarkFrame.origin = CGPoint(
                x: videoSize.width - watermarkSize.width - 20,
                y: videoSize.height - watermarkSize.height - 20
            )
        case .center:
            watermarkFrame.origin = CGPoint(
                x: (videoSize.width - watermarkSize.width) / 2,
                y: (videoSize.height - watermarkSize.height) / 2
            )
        }
        
        watermarkLayer.frame = watermarkFrame
        
        // Create parent layer for video and watermark
        let videoLayer = CALayer()
        videoLayer.frame = CGRect(origin: .zero, size: videoSize)
        
        let parentLayer = CALayer()
        parentLayer.frame = CGRect(origin: .zero, size: videoSize)
        parentLayer.addSublayer(videoLayer)
        parentLayer.addSublayer(watermarkLayer)
        
        // Create animation tool
        let animationTool = AVVideoCompositionCoreAnimationTool(
            postProcessingAsVideoLayer: videoLayer,
            in: parentLayer
        )
        
        // Create instruction
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: try await asset.load(.duration))
        
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack!)
        instruction.layerInstructions = [layerInstruction]
        
        videoComposition.instructions = [instruction]
        videoComposition.animationTool = animationTool
        
        // Export
        return try await exportComposition(
            composition,
            videoComposition: videoComposition,
            quality: quality
        )
    }
    
    // MARK: - Export
    
    private func exportComposition(
        _ composition: AVComposition,
        videoComposition: AVVideoComposition? = nil,
        audioMix: AVAudioMix? = nil,
        quality: VideoQuality
    ) async throws -> URL {
        let outputURL = fileManager.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")
        
        // Create export session
        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: quality.presetName
        ) else {
            throw BatchError.exportSessionCreationFailed
        }
        
        // Configure export session
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true
        exportSession.videoComposition = videoComposition
        exportSession.audioMix = audioMix
        
        // Video settings
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: quality.resolution.width,
            AVVideoHeightKey: quality.resolution.height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: quality.bitrate,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                AVVideoH264EntropyModeKey: AVVideoH264EntropyModeCABAC,
                AVVideoExpectedSourceFrameRateKey: quality.fps,
                AVVideoMaxKeyFrameIntervalKey: quality.fps * 10,
            ] as [String: Any]
        ]
        
        exportSession.videoSettings = videoSettings
        
        // Audio settings
        let audioSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVNumberOfChannelsKey: 2,
            AVSampleRateKey: 44100,
            AVEncoderBitRateKey: 128000
        ]
        
        exportSession.audioSettings = audioSettings
        
        // Export
        return try await withCheckedThrowingContinuation { continuation in
            exportSession.exportAsynchronously {
                switch exportSession.status {
                case .completed:
                    if let error = exportSession.error {
                        continuation.resume(throwing: error)
                    } else if let outputURL = exportSession.outputURL {
                        continuation.resume(returning: outputURL)
                    } else {
                        continuation.resume(throwing: BatchError.exportFailed(nil))
                    }
                    
                case .failed:
                    continuation.resume(throwing: exportSession.error ?? BatchError.exportFailed(nil))
                    
                case .cancelled:
                    continuation.resume(throwing: BatchError.cancelled)
                    
                default:
                    continuation.resume(throwing: BatchError.unknown)
                }
            }
        }
    }
}

// MARK: - Models

struct BatchProgress {
    let current: Int
    let total: Int
    let currentFile: String
    let progress: Float
    let status: String
}

enum VideoOperation {
    case trim(startTime: CMTime, endTime: CMTime)
    case applyFilter(_ filter: VideoFilter, intensity: Float)
    case addAudioTrack(url: URL, volume: Float)
    case adjustSpeed(_ speed: Float) // 0.5x, 1.0x, 2.0x, etc.
    case addWatermark(image: UIImage, position: WatermarkPosition, size: CGSize)
}

enum WatermarkPosition {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
    case center
}

// MARK: - Errors

enum BatchError: LocalizedError {
    case noVideoTrack
    case audioTrackNotFound
    case exportSessionCreationFailed
    case exportFailed(Error?)
    case processingFailed(video: URL, error: Error)
    case cancelled
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .noVideoTrack:
            return "No video track found in the media file."
        case .audioTrackNotFound:
            return "Audio track not found in the specified file."
        case .exportSessionCreationFailed:
            return "Failed to create export session."
        case .exportFailed(let error):
            return "Export failed: \(error?.localizedDescription ?? "Unknown error")"
        case .processingFailed(let video, let error):
            return "Failed to process video \(video.lastPathComponent): \(error.localizedDescription)"
        case .cancelled:
            return "Processing was cancelled."
        case .unknown:
            return "An unknown error occurred."
        }
    }
}
