import SwiftUI
import WatermelonDB

@main
struct ZiroFitApp: App {
    @StateObject private var appState = AppState()
    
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
        }
    }
}

class AppState: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = true
}
