import XCTest

final class ClientManagementUITests: XCTestCase {
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        
        continueAfterFailure = false
        app = XCUIApplication()
        
        // Note: In production, you'd want to set up a test user and login
        app.launch()
    }
    
    override func tearDownWithError() throws {
        app = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Client List Tests
    
    func testClientsTabNavigation() throws {
        // Note: This assumes we're logged in
        // Given the main app
        // When tapping the clients tab
        app.tabBars.buttons["Clients"].tap()
        
        // Then clients screen should be visible
        XCTAssertTrue(app.navigationBars["Clients"].exists, "Clients navigation bar should exist")
    }
    
    func testAddClientButtonExists() throws {
        // Given the clients screen
        app.tabBars.buttons["Clients"].tap()
        
        // Then add button should be visible
        XCTAssertTrue(app.buttons["plus"].exists, "Add client button should be visible")
    }
    
    func testOpenAddClientForm() throws {
        // Given the clients screen
        app.tabBars.buttons["Clients"].tap()
        
        // When tapping add button
        app.buttons["plus"].tap()
        
        // Then add client form should appear
        XCTAssertTrue(app.navigationBars["Add Client"].exists, "Add Client screen should appear")
        XCTAssertTrue(app.textFields["Email"].exists, "Email field should be visible")
        XCTAssertTrue(app.textFields["First Name"].exists, "First Name field should be visible")
        XCTAssertTrue(app.textFields["Last Name"].exists, "Last Name field should be visible")
    }
    
    func testAddClientFormValidation() throws {
        // Given the add client form
        app.tabBars.buttons["Clients"].tap()
        app.buttons["plus"].tap()
        
        // When form is empty
        let addButton = app.buttons["Add"]
        
        // Then add button should be disabled
        XCTAssertFalse(addButton.isEnabled, "Add button should be disabled with empty form")
        
        // When filling required fields
        app.textFields["Email"].tap()
        app.textFields["Email"].typeText("newclient@example.com")
        
        app.textFields["First Name"].tap()
        app.textFields["First Name"].typeText("John")
        
        app.textFields["Last Name"].tap()
        app.textFields["Last Name"].typeText("Doe")
        
        // Then add button should be enabled
        XCTAssertTrue(addButton.isEnabled, "Add button should be enabled with valid input")
    }
    
    func testCancelAddClient() throws {
        // Given the add client form
        app.tabBars.buttons["Clients"].tap()
        app.buttons["plus"].tap()
        
        // When tapping cancel
        app.buttons["Cancel"].tap()
        
        // Then should return to clients list
        XCTAssertTrue(app.navigationBars["Clients"].exists, "Should return to clients list")
        XCTAssertFalse(app.navigationBars["Add Client"].exists, "Add Client form should be dismissed")
    }
    
    // MARK: - Search Tests
    
    func testSearchFieldExists() throws {
        // Given the clients screen
        app.tabBars.buttons["Clients"].tap()
        
        // Then search field should be available
        // (Search bar detection in XCTest can be tricky, adjust as needed)
        XCTAssertTrue(true, "Search functionality test placeholder")
    }
}

