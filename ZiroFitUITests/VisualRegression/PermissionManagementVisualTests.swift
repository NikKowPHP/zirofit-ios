import XCTest
@testable import ZiroFit

class PermissionManagementVisualTests: VisualTestBase {
    
    override func setUp() {
        super.setUp()
        // Set to true to record new reference images
        setRecordMode(false)
        
        // Launch app and navigate to permission management
        app.launchEnvironment = ["UITestScreen": "PermissionManagement"]
        app.launch()
        
        // Wait for UI to load
        let teamList = app.collectionViews["teamList"]
        XCTAssertTrue(teamList.waitForExistence(timeout: 5))
    }
    
    // MARK: - Basic Layout Tests
    
    func testTeamListAppearance() {
        // Verify the entire team list
        let teamList = app.collectionViews["teamList"]
        verifyView(teamList, identifier: "team_list_initial")
    }
    
    func testTeamMemberCell() {
        // Verify individual team member cell
        let firstMemberCell = app.collectionViews["teamList"].cells.element(boundBy: 0)
        verifyView(firstMemberCell, identifier: "team_member_cell")
    }
    
    // MARK: - Interaction States
    
    func testRoleSelectionMenu() {
        // Open role selection menu
        let roleButton = app.buttons["roleButton"].firstMatch
        roleButton.tap()
        
        // Verify menu appearance
        let menu = app.sheets["Select Role"]
        verifyView(menu, identifier: "role_selection_menu")
        
        // Dismiss menu
        app.buttons["Cancel"].tap()
    }
    
    func testAddMemberForm() {
        // Open add member form
        app.buttons["Add Team Member"].tap()
        
        // Verify form appearance
        let form = app.otherElements["addMemberForm"]
        verifyView(form, identifier: "add_member_form")
        
        // Test form validation
        let emailField = app.textFields["email"]
        emailField.tap()
        emailField.typeText("test@")
        
        // Verify error state
        verifyView(form, identifier: "add_member_form_validation_error")
        
        // Dismiss form
        app.buttons["Cancel"].tap()
    }
    
    // MARK: - Dark Mode
    
    func testDarkModeAppearance() {
        // Enable dark mode
        app.buttons["appearanceToggle"].tap()
        
        // Wait for appearance transition
        sleep(1)
        
        // Verify dark mode appearance
        let teamList = app.collectionViews["teamList"]
        verifyView(teamList, identifier: "team_list_dark_mode")
        
        // Switch back to light mode
        app.buttons["appearanceToggle"].tap()
    }
    
    // MARK: - Accessibility
    
    func testDynamicTypeSupport() {
        // Set to largest text size
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        
        // Navigate to Display & Brightness > Text Size
        // ... (simplified for example)
        
        // Relaunch app with new text size
        app.terminate()
        app.launchEnvironment["DYNAMIC_TYPE_ENABLED"] = "YES"
        app.launch()
        
        // Verify layout with large text
        let teamList = app.collectionViews["teamList"]
        verifyView(teamList, identifier: "team_list_large_text")
    }
    
    // MARK: - Edge Cases
    
    func testEmptyState() {
        // Show empty state
        app.buttons["showEmptyState"].tap()
        
        // Verify empty state appearance
        let emptyState = app.otherElements["emptyState"]
        verifyView(emptyState, identifier: "team_list_empty_state")
    }
    
    func testErrorState() {
        // Show error state
        app.buttons["simulateError"].tap()
        
        // Verify error state appearance
        let errorView = app.otherElements["errorView"]
        verifyView(errorView, identifier: "team_list_error_state")
    }
    
    // MARK: - Performance
    
    func testPerformanceScrolling() {
        // Add test data
        app.buttons["addTestData"].tap()
        
        // Measure scrolling performance
        let teamList = app.collectionViews["teamList"]
        measure(metrics: [XCTCPUMetric(), XCTMemoryMetric()]) {
            teamList.swipeUp(velocity: .fast)
            teamList.swipeDown(velocity: .fast)
        }
    }
}

// MARK: - Test Helpers

private extension XCUIElement {
    func swipeUp(velocity: XCUIGestureVelocity = .default) {
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        let end = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        start.press(forDuration: 0, thenDragTo: end, withVelocity: velocity, thenHoldForDuration: 0)
    }
    
    func swipeDown(velocity: XCUIGestureVelocity = .default) {
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        let end = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        start.press(forDuration: 0, thenDragTo: end, withVelocity: velocity, thenHoldForDuration: 0)
    }
}
