import AVFoundation
import UIKit
import OSLog
import Combine

@MainActor
class VideoTrimmer {
    static let shared = VideoTrimmer()
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "VideoTrimmer")
    
    private let fileManager = FileManager.default
    private var exportSessions: [URL: AVAssetExportSession] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - Public Methods
    
    func trimVideo(
        sourceURL: URL,
        startTime: CMTime,
        endTime: CMTime,
        quality: VideoQuality = .medium,
        progress: ((Float) -> Void)? = nil
    ) async throws -> URL {
        let asset = AVURLAsset(url: sourceURL)
        
        // Validate time range
        let duration = try await asset.load(.duration)
        guard startTime < endTime, endTime <= duration else {
            throw VideoTrimmerError.invalidTimeRange
        }
        
        // Create export session
        guard let exportSession = AVAssetExportSession(
            asset: asset,
            presetName: quality.presetName
        ) else {
            throw VideoTrimmerError.exportSessionCreationFailed
        }
        
        // Configure export session
        let outputURL = try createTemporaryVideoURL()
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true
        
        // Set time range
        let timeRange = CMTimeRange(start: startTime, end: endTime)
        exportSession.timeRange = timeRange
        
        // Set video settings
        let videoTrack = try await asset.loadTracks(withMediaType: .video).first
        if let videoTrack = videoTrack {
            let videoComposition = AVMutableVideoComposition()
            videoComposition.renderSize = videoTrack.naturalSize
            videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
            
            let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
            layerInstruction.setTransform(videoTrack.preferredTransform, at: .zero)
            
            let instruction = AVMutableVideoCompositionInstruction()
            instruction.timeRange = CMTimeRange(start: .zero, duration: endTime - startTime)
            instruction.layerInstructions = [layerInstruction]
            
            videoComposition.instructions = [instruction]
            exportSession.videoComposition = videoComposition
        }
        
        // Set video settings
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
        
        // Set audio settings if audio track exists
        if try await !asset.loadTracks(withMediaType: .audio).isEmpty {
            exportSession.audioMix = nil
            exportSession.audioTimePitchAlgorithm = .timeDomain
            
            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVNumberOfChannelsKey: 2,
                AVSampleRateKey: 44100,
                AVEncoderBitRateKey: 128000
            ]
            
            exportSession.audioSettings = audioSettings
        }
        
        // Store the session
        exportSessions[outputURL] = exportSession
        
        // Export the video
        return try await withCheckedThrowingContinuation { continuation in
            // Update progress periodically
            let timer = Timer.publish(every: 0.1, on: .main, in: .common)
                .autoconnect()
                .sink { [weak self] _ in
                    guard let self = self else { return }
                    let progressValue = exportSession.progress
                    progress?(progressValue)
                    
                    if progressValue >= 1.0 || exportSession.status == .completed || exportSession.status == .failed {
                        self.cancellables.removeAll()
                    }
                }
            
            cancellables.insert(timer)
            
            exportSession.exportAsynchronously { [weak self] in
                guard let self = self else { return }
                
                defer {
                    self.exportSessions.removeValue(forKey: outputURL)
                    self.cancellables.removeAll()
                }
                
                switch exportSession.status {
                case .completed:
                    continuation.resume(returning: outputURL)
                    
                case .failed:
                    if let error = exportSession.error {
                        self.logger.error("Video export failed: \(error.localizedDescription)")
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(throwing: VideoTrimmerError.exportFailed(nil))
                    }
                    
                case .cancelled:
                    continuation.resume(throwing: VideoTrimmerError.cancelled)
                    
                default:
                    continuation.resume(throwing: VideoTrimmerError.unknown)
                }
            }
        }
    }
    
    func cancelTrimming(for url: URL) {
        exportSessions[url]?.cancelExport()
        exportSessions.removeValue(forKey: url)
        
        // Clean up the file if it exists
        if fileManager.fileExists(atPath: url.path) {
            try? fileManager.removeItem(at: url)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createTemporaryVideoURL() throws -> URL {
        let tempDir = fileManager.temporaryDirectory
        let filename = UUID().uuidString + ".mp4"
        return tempDir.appendingPathComponent(filename)
    }
    
    func getVideoDuration(url: URL) async throws -> CMTime {
        let asset = AVURLAsset(url: url)
        return try await asset.load(.duration)
    }
    
    func generatePreviewImages(
        from videoURL: URL,
        count: Int,
        maximumSize: CGSize = CGSize(width: 100, height: 100)
    ) async throws -> [UIImage] {
        let asset = AVURLAsset(url: videoURL)
        let duration = try await asset.load(.duration)
        let generator = AVAssetImageGenerator(asset: asset)
        
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = maximumSize
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        
        // Calculate time points
        var times: [NSValue] = []
        let increment = duration.seconds / Double(count + 1)
        
        for i in 1...count {
            let time = CMTime(seconds: Double(i) * increment, preferredTimescale: duration.timescale)
            times.append(NSValue(time: time))
        }
        
        // Generate images
        var images: [UIImage] = []
        
        for try await result in generator.images(for: times) {
            switch result {
            case .success(let imageResult):
                images.append(UIImage(cgImage: imageResult.image))
            case .failure(let error):
                logger.error("Failed to generate preview image: \(error.localizedDescription)")
            }
        }
        
        return images
    }
}

// MARK: - Errors

enum VideoTrimmerError: LocalizedError {
    case invalidTimeRange
    case exportSessionCreationFailed
    case exportFailed(Error?)
    case cancelled
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .invalidTimeRange:
            return "The specified time range is invalid."
        case .exportSessionCreationFailed:
            return "Failed to create video export session."
        case .exportFailed(let error):
            return "Video export failed: \(error?.localizedDescription ?? "Unknown error")"
        case .cancelled:
            return "Video trimming was cancelled."
        case .unknown:
            return "An unknown error occurred."
        }
    }
}

// MARK: - AsyncSequence for AVAssetImageGenerator

extension AVAssetImageGenerator {
    struct AsyncImageSequence: AsyncSequence {
        typealias Element = Result<AVAssetImageGenerator.CompletionHandlerResult, Swift.Error>
        
        private let generator: AVAssetImageGenerator
        private let times: [NSValue]
        
        init(generator: AVAssetImageGenerator, times: [NSValue]) {
            self.generator = generator
            self.times = times
        }
        
        func makeAsyncIterator() -> AsyncThrowingStream<AVAssetImageGenerator.CompletionHandlerResult, Error>.Iterator {
            var index = 0
            
            return AsyncThrowingStream<AVAssetImageGenerator.CompletionHandlerResult, Error> { continuation in
                if index >= times.count {
                    continuation.finish()
                    return
                }
                
                let time = times[index]
                index += 1
                
                generator.generateCGImagesAsynchronously(forTimes: [time]) { _, image, _, result, error in
                    if let error = error {
                        continuation.finish(throwing: error)
                        return
                    }
                    
                    switch result {
                    case .succeeded:
                        if let image = image {
                            continuation.yield(.success(.init(image: image, time: time, actualTime: time, result: .succeeded, error: nil)))
                        } else {
                            continuation.finish(throwing: NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to generate image"]))
                        }
                    case .failed:
                        continuation.finish(throwing: error ?? NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to generate image"]))
                    case .cancelled:
                        continuation.finish(throwing: CancellationError())
                    @unknown default:
                        continuation.finish(throwing: NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unknown error"]))
                    }
                    
                    if index >= self.times.count {
                        continuation.finish()
                    }
                }
            }.makeAsyncIterator()
        }
    }
    
    func images(for times: [NSValue]) -> AsyncImageSequence {
        return AsyncImageSequence(generator: self, times: times)
    }
}
