import Foundation
import UserNotifications
import Combine
import UIKit
import Supabase

@MainActor
final class PushNotificationService: NSObject, ObservableObject {
    static let shared = PushNotificationService()
    
    @Published private(set) var isAuthorized = false
    @Published private(set) var deviceToken: String?
    
    private let authService = AuthService.shared
    private var cancellables = Set<AnyCancellable>()
    
    override init() {
        super.init()
        setupNotificationHandling()
    }
    
    // MARK: - Public Methods
    
    func requestAuthorization() async throws -> Bool {
        let center = UNUserNotificationCenter.current()
        
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        isAuthorized = granted
        
        if granted {
            await MainActor.run {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
        
        return granted
    }
    
    func registerDeviceToken(_ token: Data) {
        let tokenString = token.map { String(format: "%02.2hhx", $0) }.joined()
        deviceToken = tokenString
        
        // Register token with backend if authenticated
        if authService.isAuthenticated {
            Task {
                await registerTokenWithBackend(tokenString)
            }
        }
    }
    
    func handleNotification(_ notification: UNNotification) {
        let userInfo = notification.request.content.userInfo
        
        // Handle notification based on type
        if let notificationType = userInfo["type"] as? String {
            switch notificationType {
            case "workout_reminder":
                handleWorkoutReminder(userInfo)
            case "booking_confirmation":
                handleBookingConfirmation(userInfo)
            case "sync_complete":
                handleSyncComplete(userInfo)
            default:
                print("Unknown notification type: \(notificationType)")
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func setupNotificationHandling() {
        // Set delegate
        UNUserNotificationCenter.current().delegate = self
        
        // Observe auth state changes to register token
        authService.$isAuthenticated
            .filter { $0 }
            .sink { [weak self] _ in
                Task { [weak self] in
                    await self?.registerTokenIfNeeded()
                }
            }
            .store(in: &cancellables)
    }
    
    private func registerTokenIfNeeded() async {
        // Check current authorization status
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        
        if settings.authorizationStatus == .authorized, let token = deviceToken {
            await registerTokenWithBackend(token)
        } else if settings.authorizationStatus == .notDetermined {
            _ = try? await requestAuthorization()
        }
    }
    
    private func registerTokenWithBackend(_ token: String) async {
        guard let userId = authService.currentUser?.id else { return }
        
        // Get auth token from Supabase
        let supabaseClient = SupabaseClient(
            supabaseURL: URL(string: AppConfig.supabaseUrl)!,
            supabaseKey: AppConfig.supabaseAnonKey
        )
        
        guard let session = try? await supabaseClient.auth.session else { return }
        
        // Build URL for push token registration
        let baseURL = AppConfig.backendApiUrl
        let urlString: String
        if baseURL.contains("/api") {
            urlString = "\(baseURL)/profile/me/push-token"
        } else {
            // Fallback to Supabase if no backend API
            urlString = "\(baseURL)/rest/v1/rpc/register_push_token"
        }
        
        guard let url = URL(string: urlString) else { return }
        
        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Encode request body
        let body: [String: Any] = [
            "push_token": token,
            "device_type": "ios"
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        // Perform request
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                if (200...299).contains(httpResponse.statusCode) {
                    print("Successfully registered push token")
                } else {
                    print("Failed to register push token: \(httpResponse.statusCode)")
                }
            }
        } catch {
            print("Error registering push token: \(error)")
        }
    }
    
    private func handleWorkoutReminder(_ userInfo: [AnyHashable: Any]) {
        // Handle workout reminder notification
        if let sessionId = userInfo["workout_session_id"] as? String {
            // Navigate to workout session or show alert
            print("Workout reminder for session: \(sessionId)")
        }
    }
    
    private func handleBookingConfirmation(_ userInfo: [AnyHashable: Any]) {
        // Handle booking confirmation notification
        if let bookingId = userInfo["booking_id"] as? String {
            print("Booking confirmation for: \(bookingId)")
        }
    }
    
    private func handleSyncComplete(_ userInfo: [AnyHashable: Any]) {
        // Handle sync complete notification
        print("Sync completed")
        // Optionally trigger UI refresh
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension PushNotificationService: UNUserNotificationCenterDelegate {
    // Handle notification when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound, .badge])
        
        // Handle the notification
        handleNotification(notification)
    }
    
    // Handle notification tap
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        handleNotification(response.notification)
        completionHandler()
    }
}

