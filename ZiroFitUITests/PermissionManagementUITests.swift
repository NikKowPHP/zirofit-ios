import XCTest

class PermissionManagementUITests: XCTestCase {
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-UITests"]
        app.launch()
        
        // Navigate to permission management screen
        loginIfNeeded()
        navigateToPermissionManagement()
    }
    
    func testViewTeamMembers() {
        // Verify team members are displayed
        XCTAssertTrue(app.staticTexts["John Doe"].exists)
        XCTAssertTrue(app.staticTexts["Jane Smith"].exists)
        
        // Verify roles are displayed
        XCTAssertTrue(app.staticTexts["Admin"].exists)
        XCTAssertTrue(app.staticTexts["Editor"].exists)
    }
    
    func testUpdateMemberRole() {
        // Find and tap the role menu for Jane Smith
        let janeRow = app.staticTexts["Jane Smith"].firstMatch
        let roleButton = janeRow.parents["TeamMemberRow"].buttons["roleButton"]
        XCTAssertTrue(roleButton.waitForExistence(timeout: 2))
        roleButton.tap()
        
        // Select new role
        let memberRole = app.buttons["Member"]
        memberRole.tap()
        
        // Verify role was updated
        XCTAssertTrue(app.staticTexts["Member"].exists)
    }
    
    func testRemoveTeamMember() {
        // Find and tap the remove button for Jane Smith
        let janeRow = app.staticTexts["Jane Smith"].firstMatch
        let moreButton = janeRow.parents["TeamMemberRow"].buttons["moreButton"]
        moreButton.tap()
        
        // Tap Remove from the action sheet
        let removeButton = app.buttons["Remove from Team"]
        removeButton.tap()
        
        // Confirm removal
        let confirmButton = app.buttons["Remove"]
        confirmButton.tap()
        
        // Verify member was removed
        XCTAssertFalse(janeRow.exists)
    }
    
    func testResendInvitation() {
        // Find and tap the resend button for the invitation
        let invitationRow = app.staticTexts["new@example.com"].firstMatch
        let resendButton = invitationRow.parents["InvitationRow"].buttons["resendButton"]
        resendButton.tap()
        
        // Verify success message
        XCTAssertTrue(app.staticTexts["Invitation sent"].exists)
    }
    
    func testAddTeamMember() {
        // Tap the add member button
        let addButton = app.buttons["Add Team Member"]
        addButton.tap()
        
        // Fill out the form
        let emailField = app.textFields["Email"]
        emailField.tap()
        emailField.typeText("new.member@example.com")
        
        let rolePicker = app.pickers["rolePicker"]
        rolePicker.pickerWheels.element.adjust(toPickerWheelValue: "Editor")
        
        // Send invitation
        let sendButton = app.buttons["Send Invitation"]
        sendButton.tap()
        
        // Verify success
        XCTAssertTrue(app.staticTexts["Invitation sent to new.member@example.com"].exists)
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
        
        // Verify we're on the right screen
        XCTAssertTrue(app.navigationBars["Team Settings"].exists)
    }
    
    // MARK: - Performance Tests
    
    func testPerformanceLoadTeamMembers() {
        measure(metrics: [XCTMemoryMetric(), XCTCPUMetric()]) {
            app.buttons["Refresh"].tap()
            XCTAssertTrue(app.staticTexts["John Doe"].waitForExistence(timeout: 5))
        }
    }
}
