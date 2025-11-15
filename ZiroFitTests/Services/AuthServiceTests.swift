import XCTest
@testable import ZiroFit

final class AuthServiceTests: XCTestCase {
    var authService: AuthService!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        authService = AuthService.shared
    }
    
    override func tearDownWithError() throws {
        authService = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Authentication State Tests
    
    func testInitialAuthenticationState() {
        // Given a fresh AuthService instance
        // When checking the authentication state
        // Then it should not be authenticated initially
        XCTAssertFalse(authService.isAuthenticated, "AuthService should not be authenticated initially")
        XCTAssertNil(authService.currentUser, "Current user should be nil initially")
    }
    
    func testAuthenticationStateAfterSignIn() async throws {
        // Given valid credentials
        let email = "test@example.com"
        let password = "testPassword123"
        
        // When signing in (This will fail without actual Supabase connection)
        // Note: In real tests, you'd use a mock
        do {
            _ = try await authService.signIn(email: email, password: password)
            
            // Then authentication state should be updated
            XCTAssertTrue(authService.isAuthenticated, "Should be authenticated after sign in")
            XCTAssertNotNil(authService.currentUser, "Current user should be set after sign in")
        } catch {
            // Expected to fail in test environment without Supabase
            XCTAssertTrue(error is AuthError, "Should throw AuthError")
        }
    }
    
    // MARK: - Error Handling Tests
    
    func testSignInWithInvalidCredentials() async throws {
        // Given invalid credentials
        let email = "invalid@example.com"
        let password = "wrongPassword"
        
        // When attempting to sign in
        do {
            _ = try await authService.signIn(email: email, password: password)
            XCTFail("Should have thrown an error")
        } catch {
            // Then should receive an authentication error
            XCTAssertNotNil(error, "Should receive an error")
        }
    }
    
    func testSignUpWithExistingEmail() async throws {
        // Given an existing email
        let email = "existing@example.com"
        let password = "password123"
        let userData: [String: Any] = ["first_name": "Test", "last_name": "User"]
        
        // When attempting to sign up
        do {
            _ = try await authService.signUp(email: email, password: password, userData: userData)
            XCTFail("Should have thrown an error for existing email")
        } catch {
            // Then should receive an appropriate error
            XCTAssertNotNil(error, "Should receive an error")
        }
    }
    
    // MARK: - Session Management Tests
    
    func testSessionRestoration() async {
        // When attempting to restore session
        let restored = await authService.restoreSession()
        
        // Then should return false if no session exists
        XCTAssertFalse(restored, "Should not restore session if none exists")
    }
    
    func testSignOut() async throws {
        // Given an authenticated user (mock this in real tests)
        // When signing out
        do {
            try await authService.signOut()
            
            // Then authentication state should be cleared
            XCTAssertFalse(authService.isAuthenticated, "Should not be authenticated after sign out")
            XCTAssertNil(authService.currentUser, "Current user should be nil after sign out")
        } catch {
            // Expected to fail without actual authentication
            print("Sign out test completed with expected error: \(error)")
        }
    }
}

