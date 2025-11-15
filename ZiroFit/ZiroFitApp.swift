import SwiftUI
import Combine
import WatermelonDB
import UserNotifications
import UIKit
import BackgroundTasks

@main
struct ZiroFitApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState(authService: AuthService.shared)
    @StateObject private var pushNotificationService = PushNotificationService.shared
    
    init() {
        // Configure WatermelonDB
        let dbPath = NSSearchPathForDirectoriesInDomains(
            .documentDirectory, .userDomainMask, true
        ).first! + "/database"
        
        // Initialize the database
        Database.setup(databasePath: dbPath, schema: Database.schema, schemaVersion: 1)
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(pushNotificationService)
                .onAppear {
                    // Request notification permissions on app launch
                    Task {
                        _ = try? await pushNotificationService.requestAuthorization()
                    }
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { userActivity in
                    // Handle universal links/deep links
                    if let url = userActivity.webpageURL {
                        handleDeepLink(url)
                    }
                }
                .onOpenURL { url in
                    // Handle custom URL schemes
                    handleDeepLink(url)
                }
        }
    }
    
    private func handleDeepLink(_ url: URL) {
        // Handle deep links from notifications
        // Example: zirofit://workout/123 or zirofit://booking/456
        print("Handling deep link: \(url)")
        
        // Parse the URL and navigate accordingly
        guard let scheme = url.scheme, scheme == "zirofit" else { return }
        
        let path = url.path
        let components = path.components(separatedBy: "/").filter { !$0.isEmpty }
        
        guard !components.isEmpty else { return }
        
        switch components[0] {
        case "workout":
            if components.count > 1 {
                let sessionId = components[1]
                print("Navigate to workout session: \(sessionId)")
                // TODO: Navigate to WorkoutSessionView
            }
        case "booking":
            if components.count > 1 {
                let bookingId = components[1]
                print("Navigate to booking: \(bookingId)")
                // TODO: Navigate to BookingView
            }
        case "client":
            if components.count > 1 {
                let clientId = components[1]
                print("Navigate to client: \(clientId)")
                // TODO: Navigate to ClientDetailView
            }
        default:
            print("Unknown deep link path: \(path)")
        }
    }
}

// MARK: - AppDelegate

class AppDelegate: NSObject, UIApplicationDelegate {
    var backgroundCompletionHandler: (() -> Void)?
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Register background tasks
        registerBackgroundTasks()
        return true
    }
    
    // Register for remote notifications
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Task { @MainActor in
            PushNotificationService.shared.registerDeviceToken(deviceToken)
        }
    }
    
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("Failed to register for remote notifications: \(error)")
    }
    
    // Handle background URL session
    func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        backgroundCompletionHandler = completionHandler
        BackgroundUploadService.shared.handleEventsForBackgroundURLSession(
            identifier: identifier,
            completionHandler: completionHandler
        )
    }
    
    // MARK: - Background Tasks
    
    private func registerBackgroundTasks() {
        // Register background refresh task
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.zirofit.background.refresh",
            using: nil
        ) { task in
            self.handleBackgroundRefresh(task: task as! BGProcessingTask)
        }
        
        // Register app refresh task
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.zirofit.background.sync",
            using: nil
        ) { task in
            self.handleBackgroundSync(task: task as! BGAppRefreshTask)
        }
    }
    
    private func handleBackgroundRefresh(task: BGProcessingTask) {
        // Schedule the next background refresh
        scheduleBackgroundRefresh()
        
        // Perform the sync
        Task {
            do {
                await SyncService.shared.sync(force: false)
                task.setTaskCompleted(success: true)
            } catch {
                print("Background refresh failed: \(error)")
                task.setTaskCompleted(success: false)
            }
        }
        
        // Set expiration handler
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
    }
    
    private func handleBackgroundSync(task: BGAppRefreshTask) {
        // Schedule the next background sync
        scheduleBackgroundSync()
        
        // Perform quick sync
        Task {
            await SyncService.shared.sync(force: false)
            task.setTaskCompleted(success: true)
        }
        
        // Set expiration handler
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
    }
    
    private func scheduleBackgroundRefresh() {
        let request = BGProcessingTaskRequest(identifier: "com.zirofit.background.refresh")
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 minutes
        
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Could not schedule background refresh: \(error)")
        }
    }
    
    private func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: "com.zirofit.background.sync")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60) // 5 minutes
        
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Could not schedule background sync: \(error)")
        }
    }
    
    // Called when app enters background
    func applicationDidEnterBackground(_ application: UIApplication) {
        scheduleBackgroundRefresh()
        scheduleBackgroundSync()
    }
}

class AppState: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = true
    
    private var cancellables = Set<AnyCancellable>()
    
    init(authService: AuthService = .shared) {
        authService.$isAuthenticated
            .receive(on: DispatchQueue.main)
            .assign(to: &$isAuthenticated)
    }
}
