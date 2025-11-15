import XCTest
@testable import ZiroFit
import WatermelonDB

final class ClientTests: XCTestCase {
    
    // MARK: - Initialization Tests
    
    func testClientInitialization() {
        // Given client data
        let userId = "user123"
        let trainerId = "trainer456"
        let status = "active"
        let notes = "Test notes"
        
        // When creating a client
        let client = Client(
            userId: userId,
            trainerId: trainerId,
            status: status,
            notes: notes
        )
        
        // Then properties should be set correctly
        XCTAssertEqual(client.userId, userId, "User ID should match")
        XCTAssertEqual(client.trainerId, trainerId, "Trainer ID should match")
        XCTAssertEqual(client.status, status, "Status should match")
        XCTAssertEqual(client.notes, notes, "Notes should match")
    }
    
    // MARK: - Status Tests
    
    func testIsActiveStatus() {
        // Given an active client
        let activeClient = Client(
            userId: "user1",
            trainerId: "trainer1",
            status: "active"
        )
        
        // When checking active status
        // Then should return true
        XCTAssertTrue(activeClient.isActive, "Active client should return true for isActive")
        
        // Given an inactive client
        let inactiveClient = Client(
            userId: "user2",
            trainerId: "trainer1",
            status: "inactive"
        )
        
        // When checking active status
        // Then should return false
        XCTAssertFalse(inactiveClient.isActive, "Inactive client should return false for isActive")
    }
    
    // MARK: - Encoding Tests
    
    func testClientEncoding() {
        // Given a client
        let client = Client(
            userId: "user123",
            trainerId: "trainer456",
            status: "active",
            notes: "Test notes"
        )
        
        // When encoding
        let encoded = client.encode()
        
        // Then all properties should be in the dictionary
        XCTAssertEqual(encoded["user_id"] as? String, "user123", "User ID should be encoded")
        XCTAssertEqual(encoded["trainer_id"] as? String, "trainer456", "Trainer ID should be encoded")
        XCTAssertEqual(encoded["status"] as? String, "active", "Status should be encoded")
        XCTAssertEqual(encoded["notes"] as? String, "Test notes", "Notes should be encoded")
    }
}

