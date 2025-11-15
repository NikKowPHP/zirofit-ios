import SwiftUI
import WatermelonDB
import UserNotifications

@main
struct ZiroFitApp: App {
    @StateObject private var appState = AppState()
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
        }
    }
    
    private func handleDeepLink(_ url: URL) {
        // Handle deep links from notifications
        // Example: zirofit://workout/123 or zirofit://booking/456
        print("Handling deep link: \(url)")
    }
}

class AppState: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = true
}
