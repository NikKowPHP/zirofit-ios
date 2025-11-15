import Foundation
import BackgroundTasks
import OSLog

class BackgroundUploadService: NSObject {
    static let shared = BackgroundUploadService()
    
    private let logger = Logger(subsystem: "com.zirofit.ios", category: "BackgroundUploadService")
    private let session: URLSession!
    private var completionHandlers: [URL: (Result<URL, Error>) -> Void] = [:]
    private var uploadTasks: [URL: URLSessionUploadTask] = [:] 
    
    private override init() {
        let config = URLSessionConfiguration.background(
            withIdentifier: "com.zirofit.background.upload"
        )
        config.isDiscretionary = false
        config.sessionSendsLaunchEvents = true
        
        super.init()
        
        self.session = URLSession(
            configuration: config,
            delegate: self,
            delegateQueue: OperationQueue()
        )
    }
    
    // MARK: - Public Methods
    
    func upload(
        fileURL: URL,
        to url: URL,
        headers: [String: String] = [:],
        completion: @escaping (Result<URL, Error>) -> Void
    ) -> URLSessionUploadTask? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            completion(.failure(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "File not found"])))
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        // Add headers
        headers.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }
        
        // Create upload task
        let task = session.uploadTask(with: request, fromFile: fileURL)
        
        // Store completion handler
        completionHandlers[fileURL] = completion
        uploadTasks[fileURL] = task
        
        // Start the upload
        task.resume()
        
        return task
    }
    
    func cancelUpload(for fileURL: URL) {
        uploadTasks[fileURL]?.cancel()
        completionHandlers.removeValue(forKey: fileURL)
        uploadTasks.removeValue(forKey: fileURL)
    }
    
    func handleEventsForBackgroundURLSession(
        identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        // Store the completion handler to call when all tasks are completed
        session.finishTasksAndInvalidate()
        completionHandler()
    }
    
    // MARK: - Background Task Scheduling
    
    static func scheduleBackgroundRefresh() {
        let request = BGProcessingTaskRequest(identifier: "com.zirofit.background.refresh")
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Could not schedule background refresh: \(error)")
        }
    }
}

// MARK: - URLSessionDelegate

extension BackgroundUploadService: URLSessionDelegate {
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async {
            guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
                  let backgroundCompletionHandler = appDelegate.backgroundCompletionHandler else {
                return
            }
            
            backgroundCompletionHandler()
            appDelegate.backgroundCompletionHandler = nil
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let originalRequest = task.originalRequest,
              let fileURL = originalRequest.url else {
            return
        }
        
        if let error = error {
            completeUpload(for: fileURL, with: .failure(error))
            return
        }
        
        // If we get here, the upload was successful
        // The response handling is done in the URLSessionDataDelegate methods
    }
    
    private func completeUpload(for fileURL: URL, with result: Result<URL, Error>) {
        DispatchQueue.main.async { [weak self] in
            self?.completionHandlers[fileURL]?(result)
            self?.completionHandlers.removeValue(forKey: fileURL)
            self?.uploadTasks.removeValue(forKey: fileURL)
            
            // Clean up the file if it's temporary
            if fileURL.pathComponents.contains(FileManager.default.temporaryDirectory.path) {
                try? FileManager.default.removeItem(at: fileURL)
            }
        }
    }
}

// MARK: - URLSessionDataDelegate

extension BackgroundUploadService: URLSessionDataDelegate {
    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let httpResponse = response as? HTTPURLResponse else {
            completionHandler(.cancel)
            return
        }
        
        if (200...299).contains(httpResponse.statusCode) {
            completionHandler(.allow)
        } else {
            let error = NSError(
                domain: "",
                code: httpResponse.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "Upload failed with status: \(httpResponse.statusCode)"]
            )
            
            if let originalRequest = dataTask.originalRequest,
               let fileURL = originalRequest.url {
                completeUpload(for: fileURL, with: .failure(error))
            }
            
            completionHandler(.cancel)
        }
    }
    
    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        // Handle the response data if needed
        // The actual response handling would depend on your API's response format
    }
}

// MARK: - URLSessionTaskDelegate

extension BackgroundUploadService: URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        let progress = Float(totalBytesSent) / Float(totalBytesExpectedToSend)
        // Update progress if needed
        // You can post a notification or use a delegate pattern here
        NotificationCenter.default.post(
            name: .uploadProgressUpdated,
            object: nil,
            userInfo: [
                "taskIdentifier": task.taskIdentifier,
                "progress": progress
            ]
        )
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let uploadProgressUpdated = Notification.Name("UploadProgressUpdated")
    static let backgroundUploadCompleted = Notification.Name("BackgroundUploadCompleted")
}
