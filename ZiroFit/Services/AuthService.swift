import Foundation
import Supabase
import Combine
import WatermelonDB

enum AuthError: Error, LocalizedError {
    case invalidCredentials
    case emailAlreadyInUse
    case weakPassword
    case userNotFound
    case networkError(Error)
    case unknownError
    case notAuthenticated
    case sessionExpired
    
    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid email or password"
        case .emailAlreadyInUse:
            return "Email already in use"
        case .weakPassword:
            return "Password is too weak"
        case .userNotFound:
            return "User not found"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unknownError:
            return "An unknown error occurred"
        case .notAuthenticated:
            return "Not authenticated"
        case .sessionExpired:
            return "Session expired. Please log in again."
        }
    }
}

@MainActor
final class AuthService: ObservableObject {
    static let shared = AuthService()
    
    private let client: SupabaseClient
    private var currentSession: Session?
    private var authStateChangeHandler: AuthStateChangeHandler?
    
    @Published private(set) var currentUser: User?
    @Published private(set) var isAuthenticated = false
    @Published private(set) var isLoading = false
    @Published var authError: AuthError?
    
    private init() {
        // Initialize Supabase client
        self.client = SupabaseClient(
            supabaseURL: URL(string: AppConfig.supabaseUrl)!,
            supabaseKey: AppConfig.supabaseAnonKey
        )
        
        // Set up auth state change listener
        setupAuthStateListener()
    }
    
    // MARK: - Authentication Methods
    
    func signUp(email: String, password: String, userData: [String: Any]) async throws -> Auth.User {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response = try await client.auth.signUp(
                email: email,
                password: password,
                data: userData
            )
            
            // Create user in the database if sign up is successful
            if let user = response.user {
                try await createUserInDatabase(user: user, userData: userData)
                return user
            }
            
            throw AuthError.unknownError
        } catch let error as AuthError {
            self.authError = error
            throw error
        } catch {
            let authError = mapAuthError(error)
            self.authError = authError
            throw authError
        }
    }
    
    func signIn(email: String, password: String) async throws -> Session {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await client.auth.signIn(email: email, password: password)
            currentSession = session
            isAuthenticated = true
            
            // Fetch and set the current user
            if let user = session.user {
                try await fetchAndSetCurrentUser(userId: user.id)
            }
            
            return session
        } catch {
            let authError = mapAuthError(error)
            self.authError = authError
            throw authError
        }
    }
    
    func signOut() async throws {
        do {
            try await client.auth.signOut()
            currentUser = nil
            currentSession = nil
            isAuthenticated = false
            
            // Clear local database if needed
            try await clearLocalData()
        } catch {
            let authError = mapAuthError(error)
            self.authError = authError
            throw authError
        }
    }
    
    func resetPassword(email: String) async throws {
        do {
            try await client.auth.resetPasswordForEmail(email)
        } catch {
            let authError = mapAuthError(error)
            self.authError = authError
            throw authError
        }
    }
    
    // MARK: - Session Management
    
    func restoreSession() async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            if let session = try await client.auth.session {
                currentSession = session
                isAuthenticated = true
                
                // Fetch and set the current user
                try await fetchAndSetCurrentUser(userId: session.user.id)
                return true
            }
            return false
        } catch {
            print("Error restoring session: \(error)")
            return false
        }
    }
    
    func refreshSession() async throws {
        do {
            let session = try await client.auth.refreshSession(refreshToken: currentSession?.refreshToken ?? "")
            currentSession = session
            isAuthenticated = true
        } catch {
            let authError = mapAuthError(error)
            self.authError = authError
            throw authError
        }
    }
    
    // MARK: - User Management
    
    func updateUserProfile(data: [String: Any]) async throws -> User {
        guard let currentUser = currentUser else {
            throw AuthError.notAuthenticated
        }
        
        do {
            // Update in Supabase Auth
            let updatedUser = try await client.auth.update(user: data)
            
            // Update in our database
            try await updateUserInDatabase(userId: currentUser.id, data: data)
            
            // Refresh local user
            try await fetchAndSetCurrentUser(userId: currentUser.id)
            
            return updatedUser
        } catch {
            let authError = mapAuthError(error)
            self.authError = authError
            throw authError
        }
    }
    
    // MARK: - Private Methods
    
    private func setupAuthStateListener() {
        authStateChangeHandler = client.auth.onAuthStateChange { [weak self] event, session in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                switch event {
                case .signedIn:
                    self.isAuthenticated = true
                    self.currentSession = session
                    if let user = session?.user {
                        Task {
                            try? await self.fetchAndSetCurrentUser(userId: user.id)
                        }
                    }
                    
                case .signedOut, .userDeleted:
                    self.isAuthenticated = false
                    self.currentUser = nil
                    self.currentSession = nil
                    
                case .passwordRecovery, .tokenRefreshed, .userUpdated:
                    // Handle these cases if needed
                    break
                    
                @unknown default:
                    break
                }
            }
        }
    }
    
    private func fetchAndSetCurrentUser(userId: String) async throws {
        do {
            // First try to get from local database
            if let localUser: User = try await database.collections.get(table: "users")
                .find(id: userId) {
                self.currentUser = localUser
            }
            
            // Then try to sync from remote
            let user: User = try await client.database
                .from("users")
                .select()
                .eq("id", value: userId)
                .single()
                .execute()
                .value
            
            // Save to local database
            try await database.write { db in
                try db.insertOrUpdate(user, into: "users")
            }
            
            self.currentUser = user
            
        } catch {
            // If we can't fetch from remote but have a local copy, use that
            if self.currentUser == nil {
                throw AuthError.userNotFound
            }
        }
    }
    
    private func createUserInDatabase(user: Auth.User, userData: [String: Any]) async throws {
        var userData = userData
        userData["id"] = user.id
        userData["email"] = user.email
        userData["created_at"] = Date().timeIntervalSince1970
        userData["updated_at"] = Date().timeIntervalSince1970
        
        let _: User = try await client.database
            .from("users")
            .insert(userData)
            .select()
            .single()
            .execute()
            .value
    }
    
    private func updateUserInDatabase(userId: String, data: [String: Any]) async throws {
        var updateData = data
        updateData["updated_at"] = Date().timeIntervalSince1970
        
        let _: User = try await client.database
            .from("users")
            .update(updateData)
            .eq("id", value: userId)
            .select()
            .single()
            .execute()
            .value
    }
    
    private func clearLocalData() async throws {
        // Clear all local data except for public data
        try await database.write { db in
            try db.execute(sql: "DELETE FROM users WHERE id != ?", arguments: [""]) // Keep public user if any
            try db.execute(sql: "DELETE FROM clients")
            try db.execute(sql: "DELETE FROM workout_sessions")
            try db.execute(sql: "DELETE FROM exercises")
            try db.execute(sql: "DELETE FROM exercise_sets")
            try db.execute(sql: "DELETE FROM client_exercise_logs")
        }
    }
    
    private func mapAuthError(_ error: Error) -> AuthError {
        let nsError = error as NSError
        
        // Map Supabase Auth errors
        if nsError.domain == "Supabase.Auth" {
            switch nsError.code {
            case 400:
                return .invalidCredentials
            case 401:
                return .notAuthenticated
            case 403:
                return .sessionExpired
            default:
                return .unknownError
            }
        }
        
        // Map network errors
        let nsErrorCodes = [NSURLErrorNotConnectedToInternet, NSURLErrorTimedOut, NSURLErrorNetworkConnectionLost]
        if nsError.domain == NSURLErrorDomain, nsErrorCodes.contains(nsError.code) {
            return .networkError(error)
        }
        
        // Map specific error messages
        let errorMessage = error.localizedDescription.lowercased()
        if errorMessage.contains("email already in use") {
            return .emailAlreadyInUse
        } else if errorMessage.contains("password") && errorMessage.contains("weak") {
            return .weakPassword
        } else if errorMessage.contains("user not found") {
            return .userNotFound
        }
        
        return .unknownError
    }
}
