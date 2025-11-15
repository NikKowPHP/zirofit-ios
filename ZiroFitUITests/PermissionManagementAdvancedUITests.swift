import XCTest

class PermissionManagementAdvancedUITests: XCTestCase {
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-UITests", "-MockNetworkErrors"]
        app.launch()
        
        loginIfNeeded()
        navigateToPermissionManagement()
    }
    
    // MARK: - Error State Tests
    
    func testNetworkErrorWhenLoadingTeam() {
        // Simulate network error
        app.buttons["Simulate Network Error"].tap()
        
        // Verify error message is shown
        XCTAssertTrue(app.staticTexts["Unable to load team. Please try again."].exists)
        
        // Test retry functionality
        app.buttons["Retry"].tap()
        XCTAssertTrue(app.staticTexts["John Doe"].waitForExistence(timeout: 2))
    }
    
    func testInvalidEmailWhenAddingMember() {
        // Open add member screen
        app.buttons["Add Team Member"].tap()
        
        // Enter invalid email
        let emailField = app.textFields["Email"]
        emailField.tap()
        emailField.typeText("invalid-email")
        
        // Verify validation error
        XCTAssertTrue(app.staticTexts["Please enter a valid email address"].exists)
        
        // Verify button is disabled
        XCTAssertFalse(app.buttons["Send Invitation"].isEnabled)
    }
    
    // MARK: - Accessibility Tests
    
    func testVoiceOverCompatibility() {
        // Enable VoiceOver for the test
        XCUIDevice.shared.perform(NSSelectorFromString("setIsVoiceOverRunning:"), with: true)
        
        // Verify all interactive elements have labels
        app.buttons.matching(identifier: "roleButton").allElementsBoundByIndex.forEach { button in
            XCTAssertFalse(button.label.isEmpty, "Button should have an accessibility label")
        }
        
        // Test navigation with VoiceOver
        app.buttons["Add Team Member"].tap()
        XCTAssertTrue(app.navigationBars["Add Team Member"].exists)
        
        // Clean up
        XCUIDevice.shared.perform(NSSelectorFromString("setIsVoiceOverRunning:"), with: false)
    }
    
    func testDynamicTypeSupport() {
        // Set to largest text size
        app.launchArguments.append("-UIPreferredContentSizeCategoryName:UICTContentSizeCategoryAccessibilityXXXL")
        app.terminate()
        app.launch()
        
        // Verify UI elements are visible and accessible
        XCTAssertTrue(app.buttons["Add Team Member"].isHittable)
        
        // Test scrolling if needed
        app.swipeUp()
        app.swipeDown()
    }
    
    // MARK: - Localization Tests
    
    func testRightToLeftLanguageSupport() {
        // Set to RTL language
        app.launchArguments.append("-AppleTextDirection")
        app.launchArguments.append("YES")
        app.launchArguments.append("-NSForceRightToLeftWritingDirection")
        app.launchArguments.append("YES")
        
        app.terminate()
        app.launch()
        
        // Verify RTL layout
        let firstCell = app.cells.firstMatch
        let screenWidth = app.windows.firstMatch.frame.width
        XCTAssert(firstCell.frame.maxX > screenWidth / 2, "Content should be right-aligned in RTL")
    }
    
    // MARK: - Dark Mode Tests
    
    func testDarkModeAppearance() {
        // Enable dark mode
        app.buttons["Toggle Appearance"].tap()
        
        // Verify dark mode colors
        let backgroundColor = app.windows.firstMatch.otherElements["background"].value as? String
        XCTAssertEqual(backgroundColor, "Dark", "Background should be dark")
        
        // Test text contrast
        let textColor = app.staticTexts["John Doe"].value as? String
        XCTAssertNotEqual(textColor, backgroundColor, "Text should be visible against background")
    }
    
    // MARK: - Performance Tests
    
    func testScrollPerformance() {
        // Add many team members for testing
        app.buttons["Add Test Data"].tap()
        
        // Measure scroll performance
        let teamList = app.collectionViews["teamList"]
        measure(metrics: [XCTCPUMetric(), XCTMemoryMetric()]) {
            teamList.swipeUp()
            teamList.swipeDown()
        }
    }
    
    // MARK: - Helper Methods
    
    private func loginIfNeeded() {
        // Skip login if already logged in
        if app.buttons["Login"].exists {
            app.textFields["email"].tap()
            app.textFields["email"].typeText("test@example.com")
            
            let passwordSecureField = app.secureTextFields["password"]
            passwordSecureField.tap()
            passwordSecureField.typeText("password123")
            
            app.buttons["Login"].tap()
        }
    }
    
    private func navigateToPermissionManagement() {
        // Navigate to settings
        let settingsButton = app.tabBars.buttons["Settings"]
        settingsButton.tap()
        
        // Tap on team settings
        let teamCell = app.cells["teamSettingsCell"]
        teamCell.tap()
    }
    
    // MARK: - Test Data Generation
    
    private func generateTestMembers(count: Int) -> [String] {
        return (1...count).map { "Test User \($0)" }
    }
}

// MARK: - Test Extensions

extension XCUIElement {
    func forceTap() {
        if self.isHittable {
            self.tap()
        } else {
            let coordinate = self.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            coordinate.tap()
        }
    }
    
    func waitForExistence(timeout: TimeInterval) -> Bool {
        return self.waitForExistence(timeout: timeout)
    }
}
