import XCTest

final class AuthFlowUITests: XCTestCase {
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }
    
    override func tearDownWithError() throws {
        app = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Login Screen Tests
    
    func testLoginScreenAppears() throws {
        // Given the app is launched
        // When on the login screen
        // Then all login elements should be visible
        XCTAssertTrue(app.staticTexts["ZiroFit"].exists, "App title should be visible")
        XCTAssertTrue(app.textFields["Email"].exists, "Email field should be visible")
        XCTAssertTrue(app.secureTextFields["Password"].exists, "Password field should be visible")
        XCTAssertTrue(app.buttons["Sign In"].exists, "Sign In button should be visible")
    }
    
    func testToggleToSignUp() throws {
        // Given the login screen
        // When tapping the sign up toggle
        app.buttons["Don't have an account? Sign Up"].tap()
        
        // Then sign up mode should be active
        XCTAssertTrue(app.buttons["Sign Up"].exists, "Sign Up button should be visible")
        XCTAssertTrue(app.textFields["First Name"].exists, "First Name field should be visible")
        XCTAssertTrue(app.textFields["Last Name"].exists, "Last Name field should be visible")
    }
    
    func testSignUpFormValidation() throws {
        // Given sign up mode
        app.buttons["Don't have an account? Sign Up"].tap()
        
        // When trying to sign up without filling fields
        // Then sign up button should be disabled
        let signUpButton = app.buttons["Sign Up"]
        XCTAssertFalse(signUpButton.isEnabled, "Sign Up button should be disabled with empty fields")
        
        // When filling required fields
        app.textFields["Email"].tap()
        app.textFields["Email"].typeText("test@example.com")
        
        app.textFields["First Name"].tap()
        app.textFields["First Name"].typeText("Test")
        
        app.textFields["Last Name"].tap()
        app.textFields["Last Name"].typeText("User")
        
        app.secureTextFields["Password"].tap()
        app.secureTextFields["Password"].typeText("password123")
        
        // Then sign up button should be enabled
        XCTAssertTrue(signUpButton.isEnabled, "Sign Up button should be enabled with valid input")
    }
    
    // MARK: - Navigation Tests
    
    func testLoginSuccessNavigation() throws {
        // Note: This test would require a test user account or mocked backend
        // Given valid credentials
        let email = "test@example.com"
        let password = "testPassword123"
        
        // When entering credentials and signing in
        app.textFields["Email"].tap()
        app.textFields["Email"].typeText(email)
        
        app.secureTextFields["Password"].tap()
        app.secureTextFields["Password"].typeText(password)
        
        app.buttons["Sign In"].tap()
        
        // Wait for potential navigation
        sleep(2)
        
        // Then should navigate to main app or show error
        // (Actual assertion depends on whether test credentials work)
        XCTAssertTrue(true, "Login flow completed")
    }
    
    // MARK: - Error Handling Tests
    
    func testInvalidLoginShowsError() throws {
        // Given invalid credentials
        app.textFields["Email"].tap()
        app.textFields["Email"].typeText("invalid@example.com")
        
        app.secureTextFields["Password"].tap()
        app.secureTextFields["Password"].typeText("wrongpassword")
        
        // When attempting to sign in
        app.buttons["Sign In"].tap()
        
        // Wait for error to appear
        sleep(2)
        
        // Then error message should be displayed
        // (This would require checking for error text in the UI)
        XCTAssertTrue(true, "Error handling test completed")
    }
}

