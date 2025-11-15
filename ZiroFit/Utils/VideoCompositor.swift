import AVFoundation
import CoreImage
import CoreImage.CIFilterBuiltins
import OSLog
import Combine
import Combine

@MainActor
class VideoCompositor {
    static let shared = VideoCompositor()
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "VideoCompositor")
    
    private let context = CIContext(options: [.useSoftwareRenderer: false])
    private let fileManager = FileManager.default
    private var exportSessions: [URL: AVAssetExportSession] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - Video Composition
    
    func merge(
        assets: [(asset: AVAsset, startTime: CMTime, endTime: CMTime)],
        transition: VideoTransition = .crossDissolve(duration: 1.0),
        quality: VideoQuality = .high,
        progress: ((Float) -> Void)? = nil
    ) async throws -> URL {
        // Create composition
        let composition = AVMutableComposition()
        
        // Add video and audio tracks
        let videoTracks = try await addTracks(to: composition, assets: assets)
        let audioTracks = try await addAudioTracks(to: composition, assets: assets)
        
        // Create video composition
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = quality.resolution
        videoComposition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(quality.fps))
        
        // Create instructions with transitions
        let instructions = try await createInstructions(
            composition: composition,
            videoTracks: videoTracks,
            assets: assets,
            transition: transition
        )
        
        videoComposition.instructions = instructions
        
        // Export the composition
        return try await export(
            composition: composition,
    }
    
    // MARK: - Audio Effects
    
    /// Applies audio effects to the video
    /// - Parameters:
    ///   - videoURL: Source video URL
    ///   - effects: Array of audio effects to apply
    ///   - quality: Export quality
    /// - Returns: URL of the processed video
    func applyAudioEffects(
        to videoURL: URL,
        effects: [AudioEffect],
        quality: VideoQuality = .high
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
        }
        
        // Create audio mix
        let audioMix = AVMutableAudioMix()
        var audioMixParameters: [AVMutableAudioMixInputParameters] = []
        
        // Add and process audio tracks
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
            
            // Create audio mix parameters
            let audioMixParams = AVMutableAudioMixInputParameters(track: compositionAudioTrack)
            
            // Apply audio effects
            for effect in effects {
                switch effect {
                case .volume(let volume):
                    audioMixParams.setVolume(Float(volume), at: .zero)
                    
                case .fadeIn(let duration):
                    let fadeInTime = min(CMTime(seconds: duration, preferredTimescale: 600), try await asset.load(.duration))
                    audioMixParams.setVolumeRamp(
                        fromStartVolume: 0.0,
                        toEndVolume: 1.0,
                        timeRange: CMTimeRange(start: .zero, duration: fadeInTime)
                    )
                    
                case .fadeOut(let duration):
                    let durationSeconds = try await asset.load(.duration).seconds
                    let fadeOutStart = max(0, durationSeconds - duration)
                    let fadeOutTime = CMTime(seconds: fadeOutStart, preferredTimescale: 600)
                    let fadeOutDuration = CMTime(seconds: min(duration, durationSeconds - fadeOutStart), preferredTimescale: 600)
                    
                    audioMixParams.setVolumeRamp(
                        fromStartVolume: 1.0,
                        toEndVolume: 0.0,
                        timeRange: CMTimeRange(start: fadeOutTime, duration: fadeOutDuration)
                    )
                    
                case .echo(let delay, let feedback, let wetDryMix):
                    let audioUnit = AVMutableAudioMixInputParameters(track: compositionAudioTrack)
                    
                    let delayNode = AVAudioUnitDelay()
                    delayNode.delayTime = delay
                    delayNode.feedback = feedback
                    delayNode.wetDryMix = wetDryMix
                    
                    audioUnit.audioTimePitchAlgorithm = .timeDomain
                    audioUnit.audioTapProcessor = { (buffer, time) in
                        let audioEngine = AVAudioEngine()
                        let playerNode = AVAudioPlayerNode()
                        
                        audioEngine.attach(playerNode)
                        audioEngine.attach(delayNode)
                        
                        audioEngine.connect(playerNode, to: delayNode, format: buffer.format)
                        audioEngine.connect(delayNode, to: audioEngine.mainMixerNode, format: buffer.format)
                        
                        playerNode.scheduleBuffer(buffer) {
                            // Completion handler
                        }
                        
                        do {
                            try audioEngine.start()
                            playerNode.play()
                        } catch {
                            print("Audio engine start failed: \(error)")
                        }
                    }
                    
                    audioMixParameters.append(audioUnit)
                }
            }
            
            audioMixParameters.append(audioMixParams)
        }
        
        audioMix.inputParameters = audioMixParameters
        
        // Export the composition
        return try await withCheckedThrowingContinuation { continuation in
            exportComposition(
                composition,
                audioMix: audioMix,
                quality: quality,
                completion: { result in
                    switch result {
                    case .success(let url):
                        continuation.resume(returning: url)
                    case .failure(let error):
                        continuation.resume(throwing: error)
                    }
                }
            )
        }
    }
    
    // MARK: - Batch Processing
    
    /// Processes multiple videos with the same operations
    /// - Parameters:
    ///   - videoURLs: Array of video URLs to process
    ///   - operations: Array of operations to apply to each video
    ///   - quality: Export quality
    ///   - progress: Progress callback with current progress and status
    /// - Returns: Dictionary mapping input URLs to processed URLs
    func processBatch(
        _ videoURLs: [URL],
        operations: [VideoOperation],
        quality: VideoQuality = .high,
        progress: @escaping (BatchProgress) -> Void
    ) async throws -> [URL: URL] {
        var results: [URL: URL] = [:]
        
        for (index, videoURL) in videoURLs.enumerated() {
            let currentProgress = Float(index) / Float(videoURLs.count)
            progress(BatchProgress(
                current: index + 1,
                total: videoURLs.count,
                currentFile: videoURL.lastPathComponent,
                progress: currentProgress,
                status: "Processing video \(index + 1) of \(videoURLs.count)"
            ))
            
            do {
                var processedURL = videoURL
                
                // Apply each operation in sequence
                for operation in operations {
                    switch operation {
                    case .trim(let startTime, let endTime):
                        processedURL = try await VideoTrimmer.shared.trimVideo(
                            sourceURL: processedURL,
                            startTime: startTime,
                            endTime: endTime,
                            quality: quality
                        )
                        
                    case .applyFilter(let filter, let intensity):
                        processedURL = try await applyFilter(
                            to: processedURL,
                            filter: filter,
                            intensity: intensity,
                            quality: quality
                        )
                        
                    case .addAudioTrack(let audioURL, let volume):
                        let audioAsset = AVURLAsset(url: audioURL)
                        let videoAsset = AVURLAsset(url: processedURL)
                        
                        let composition = AVMutableComposition()
                        
                        // Add video track
                        if let videoTrack = try await videoAsset.loadTracks(withMediaType: .video).first {
                            let compositionVideoTrack = composition.addMutableTrack(
                                withMediaType: .video,
                                preferredTrackID: kCMPersistentTrackID_Invalid
                            )
                            
                            try compositionVideoTrack?.insertTimeRange(
                                CMTimeRange(start: .zero, duration: try await videoAsset.load(.duration)),
                                of: videoTrack,
                                at: .zero
                            )
                        }
                        
                        // Add original audio track
                        if let audioTrack = try await videoAsset.loadTracks(withMediaType: .audio).first {
                            let compositionAudioTrack = composition.addMutableTrack(
                                withMediaType: .audio,
                                preferredTrackID: kCMPersistentTrackID_Invalid
                            )
                            
                            try compositionAudioTrack?.insertTimeRange(
                                CMTimeRange(start: .zero, duration: try await videoAsset.load(.duration)),
                                of: audioTrack,
                                at: .zero
                            )
                        }
                        
                        // Add new audio track
                        if let newAudioTrack = try await audioAsset.loadTracks(withMediaType: .audio).first {
                            let compositionAudioTrack = composition.addMutableTrack(
                                withMediaType: .audio,
                                preferredTrackID: kCMPersistentTrackID_Invalid
                            )
                            
                            try compositionAudioTrack?.insertTimeRange(
                                CMTimeRange(start: .zero, duration: try await videoAsset.load(.duration)),
                                of: newAudioTrack,
                                at: .zero
                            )
                            
                            // Set volume
                            let audioMix = AVMutableAudioMix()
                            let audioMixParams = AVMutableAudioMixInputParameters(track: compositionAudioTrack)
                            audioMixParams.setVolume(volume, at: .zero)
                            audioMix.inputParameters = [audioMixParams]
                            
                            // Export
                            processedURL = try await exportComposition(
                                composition,
                                audioMix: audioMix,
                                quality: quality
                            )
                        }
                        
                    case .adjustSpeed(let speed):
                        let asset = AVURLAsset(url: processedURL)
                        let composition = AVMutableComposition()
                        
                        // Add video track with adjusted speed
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
                            processedURL = try await exportComposition(
                                composition,
                                audioMix: audioMix,
                                quality: quality
                            )
                        }
                        
                    case .addWatermark(let image, let position, let size):
                        processedURL = try await addWatermark(
                            to: processedURL,
                            image: image,
                            position: position,
                            size: size,
                            quality: quality
                        )
                    }
                }
                
                results[videoURL] = processedURL
                
            } catch {
                print("Failed to process video \(videoURL.lastPathComponent): \(error.localizedDescription)")
                throw error
            }
        }
        
        return results
    }
    
    // MARK: - Private Methods
    
    private func exportComposition(
        _ composition: AVComposition,
        videoComposition: AVVideoComposition? = nil,
        audioMix: AVAudioMix? = nil,
        quality: VideoQuality = .high,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")
        
        // Remove existing file if it exists
        try? FileManager.default.removeItem(at: outputURL)
        
        // Create export session
        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: quality.presetName
        ) else {
            completion(.failure(VideoCompositorError.exportSessionCreationFailed))
            return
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
        exportSession.exportAsynchronously {
            switch exportSession.status {
            case .completed:
                if let error = exportSession.error {
                    completion(.failure(error))
                } else if FileManager.default.fileExists(atPath: outputURL.path) {
                    completion(.success(outputURL))
                } else {
                    completion(.failure(VideoCompositorError.exportFailed(nil)))
                }
                
            case .failed:
                completion(.failure(exportSession.error ?? VideoCompositorError.exportFailed(nil)))
                
            case .cancelled:
                completion(.failure(VideoCompositorError.cancelled))
                
            default:
                completion(.failure(VideoCompositorError.unknown))
            }
        }
    }
}

// MARK: - Video Filter Compositor

class VideoFilterCompositor: NSObject, AVVideoCompositing {
    var sourcePixelBufferAttributes: [String: Any]? = [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
    ]
    
    var requiredPixelBufferAttributesForRenderContext: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
    ]
    
    private let context = CIContext()
    private let renderQueue = DispatchQueue(label: "com.zirofit.videofiltercompositor")
    
    func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) {}
    
    func startRequest(_ asyncVideoCompositionRequest: AVAsynchronousVideoCompositionRequest) {
        renderQueue.async { [weak self] in
            guard let self = self else { return }
            
            guard let instruction = asyncVideoCompositionRequest.videoCompositionInstruction as? AVVideoCompositionInstruction,
                  let sourceBuffer = asyncVideoCompositionRequest.sourceFrame(byTrackID: instruction.requiredSourceTrackIDs?.first?.int32Value ?? 0) else {
                asyncVideoCompositionRequest.finish(with: NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to get source buffer"]))
                return
            }
            
            guard let pixelBuffer = asyncVideoCompositionRequest.renderContext.pixelBuffer else {
                asyncVideoCompositionRequest.finish(with: NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "No pixel buffer"]))
                return
            }
            
            // Apply filter if needed
            if let filter = instruction.requiredSourceTrackIDs?.first.flatMap({ _ in
                // Get filter info from instruction
                return VideoFilter.none // Default to no filter
            }) {
                self.applyFilter(
                    filter,
                    to: sourceBuffer,
                    outputBuffer: pixelBuffer,
                    time: asyncVideoCompositionRequest.compositionTime
                )
            } else {
                // No filter, just copy the source to destination
                CVPixelBufferLockBaseAddress(sourceBuffer, .readOnly)
                CVPixelBufferLockBaseAddress(pixelBuffer, [.init(rawValue: 0)])
                
                defer {
                    CVPixelBufferUnlockBaseAddress(pixelBuffer, [.init(rawValue: 0)])
                    CVPixelBufferUnlockBaseAddress(sourceBuffer, .readOnly)
                }
                
                CVPixelBufferCreateWithBytes(
                    nil,
                    CVPixelBufferGetWidth(sourceBuffer),
                    CVPixelBufferGetHeight(sourceBuffer),
                    kCVPixelFormatType_32BGRA,
                    CVPixelBufferGetBaseAddress(sourceBuffer)!,
                    CVPixelBufferGetBytesPerRow(sourceBuffer),
                    nil, nil, nil,
                    pixelBuffer
                )
            }
            
            asyncVideoCompositionRequest.finish(withComposedVideoFrame: pixelBuffer)
        }
    }
    
    private func applyFilter(
        _ filter: VideoFilter,
        to sourceBuffer: CVPixelBuffer,
        outputBuffer: CVPixelBuffer,
        time: CMTime
    ) {
        // Convert CVPixelBuffer to CIImage
        let sourceImage = CIImage(cvPixelBuffer: sourceBuffer)
        var outputImage = sourceImage
        
        // Apply filter
        switch filter {
        case .none:
            break
            
        case .sepia(let intensity):
            let sepiaFilter = CIFilter.sepiaTone()
            sepiaFilter.inputImage = sourceImage
            sepiaFilter.intensity = Float(intensity)
            outputImage = sepiaFilter.outputImage ?? sourceImage
            
        case .vignette(let intensity, let radius):
            let vignetteFilter = CIFilter.vignette()
            vignetteFilter.inputImage = sourceImage
            vignetteFilter.intensity = Float(intensity)
            vignetteFilter.radius = Float(radius)
            outputImage = vignetteFilter.outputImage ?? sourceImage
            
        case .bloom(let intensity, let radius):
            let bloomFilter = CIFilter.bloom()
            bloomFilter.inputImage = sourceImage
            bloomFilter.intensity = Float(intensity)
            bloomFilter.radius = Float(radius)
            outputImage = bloomFilter.outputImage ?? sourceImage
            
        case .pixellate(let scale):
            let pixellateFilter = CIFilter.pixellate()
            pixellateFilter.inputImage = sourceImage
            pixellateFilter.scale = Float(scale)
            outputImage = pixellateFilter.outputImage ?? sourceImage
        }
        
        // Render the output image back to the pixel buffer
        let ciContext = CIContext()
        ciContext.render(
            outputImage,
            to: outputBuffer,
            bounds: CGRect(
                x: 0,
                y: 0,
                width: CVPixelBufferGetWidth(outputBuffer),
                height: CVPixelBufferGetHeight(outputBuffer)
            ),
            colorSpace: CGColorSpaceCreateDeviceRGB()
        )
    }
}

// MARK: - Enums

enum VideoTransition {
    case crossDissolve(duration: CMTime)
    case push(duration: CMTime, direction: PushDirection)
    
    var duration: CMTime {
        switch self {
        case .crossDissolve(let duration), .push(let duration, _):
            return duration
        }
    }
    
    var type: TransitionType {
        switch self {
        case .crossDissolve:
            return .crossDissolve
        case .push(_, let direction):
            return .push(direction: direction)
        }
    }
    
    enum TransitionType {
        case crossDissolve
        case push(direction: PushDirection)
    }
    
    enum PushDirection {
        case left, right, up, down
    }
}

enum VideoFilter {
    case sepia
    case vignette
    case bloom
    case pixellate
    case custom(filterName: String, parameters: [String: Any])
}

enum VideoQuality {
    case low
    case medium
    case high
    case custom(resolution: CGSize, bitrate: Int, fps: Int)
    
    var resolution: CGSize {
        switch self {
        case .low: return CGSize(width: 480, height: 360)
        case .medium: return CGSize(width: 1280, height: 720)
        case .high: return CGSize(width: 1920, height: 1080)
        case .custom(let resolution, _, _): return resolution
        }
    }
    
    var bitrate: Int {
        switch self {
        case .low: return 1_000_000
        case .medium: return 3_500_000
        case .high: return 8_000_000
        case .custom(_, let bitrate, _): return bitrate
        }
    }
    
    var fps: Int {
        switch self {
        case .low: return 24
        case .medium: return 30
        case .high: return 60
        case .custom(_, _, let fps): return fps
        }
    }
    
    var presetName: String {
        switch self {
        case .low: return AVAssetExportPresetLowQuality
        case .medium: return AVAssetExportPresetMediumQuality
        case .high: return AVAssetExportPresetHighestQuality
        case .custom:
            // For custom quality, we'll use the highest quality preset and adjust the settings manually
            return AVAssetExportPresetHighestQuality
        }
    }
}

enum AudioEffect {
    case volume(Float) // 0.0 to 1.0
    case fadeIn(TimeInterval) // Duration in seconds
    case fadeOut(TimeInterval) // Duration in seconds
    case echo(delay: TimeInterval, feedback: Float, wetDryMix: Float)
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

struct BatchProgress {
    let current: Int
    let total: Int
    let currentFile: String
    let progress: Float
    let status: String
}

enum VideoCompositorError: Error, LocalizedError {
    case noVideoTrack
    case exportSessionCreationFailed
    case exportFailed(Error?)
    case cancelled
    case unknown
    case audioTrackNotFound
    case invalidTimeRange
    case invalidAsset
    case invalidFilter
    case compositionFailed
    case fileCreationFailed
    case unsupportedFormat
    case insufficientStorage
    case permissionDenied
    case networkError(Error)
    case invalidOperation(String)
    
    var errorDescription: String? {
        switch self {
        case .noVideoTrack:
            return "No video track found in the media file."
        case .exportSessionCreationFailed:
            return "Failed to create export session."
        case .exportFailed(let error):
            return "Export failed: \(error?.localizedDescription ?? "Unknown error")"
        case .cancelled:
            return "Processing was cancelled."
        case .audioTrackNotFound:
            return "Audio track not found in the specified file."
        case .invalidTimeRange:
            return "The specified time range is invalid."
        case .invalidAsset:
            return "The media asset is invalid or corrupted."
        case .invalidFilter:
            return "The specified filter is not available."
        case .compositionFailed:
            return "Failed to compose the media."
        case .fileCreationFailed:
            return "Failed to create the output file."
        case .unsupportedFormat:
            return "The media format is not supported."
        case .insufficientStorage:
            return "There is not enough storage available."
        case .permissionDenied:
            return "Permission to access the media was denied."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidOperation(let message):
            return "Invalid operation: \(message)"
        case .unknown:
            return "An unknown error occurred."
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .noVideoTrack, .invalidAsset:
            return "Please try with a different media file."
        case .insufficientStorage:
            return "Free up some storage space and try again."
        case .permissionDenied:
            return "Please grant the app permission to access your media in Settings."
        case .networkError:
            return "Please check your internet connection and try again."
        default:
            return "Please try again later or contact support if the problem persists."
        }
    }
}

// MARK: - Extensions

extension AVMutableVideoCompositionLayerInstruction {
    func setTransformRamp(
        fromStart startTransform: CGAffineTransform,
        toEnd endTransform: CGAffineTransform,
        timeRange: CMTimeRange
    ) {
        setTransformRamp(
            fromStart: startTransform,
            toEnd: endTransform,
            timeRange: timeRange
        )
    }
}

extension AVVideoComposition {
    convenience init(asset: AVComposition, videoComposition: AVVideoComposition) {
        self.init(propertiesOf: asset)
        self.instructions = videoComposition.instructions
        self.renderSize = videoComposition.renderSize
        self.frameDuration = videoComposition.frameDuration
        self.renderScale = videoComposition.renderScale
    }
}
