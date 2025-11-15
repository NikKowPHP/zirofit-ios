import XCTest
@testable import ZiroFit
import Combine

class PermissionManagementViewModelTests: XCTestCase {
    var viewModel: PermissionManagementViewModel!
    var mockTeamService: MockTeamService!
    var cancellables: Set<AnyCancellable> = []
    
    override func setUp() {
        super.setUp()
        mockTeamService = MockTeamService()
        viewModel = PermissionManagementViewModel(teamService: mockTeamService)
    }
    
    override func tearDown() {
        viewModel = nil
        mockTeamService = nil
        cancellables.removeAll()
        super.tearDown()
    }
    
    // MARK: - Initial State Tests
    
    func testInitialState() {
        XCTAssertTrue(viewModel.teamMembers.isEmpty)
        XCTAssertTrue(viewModel.pendingInvitations.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.error)
        XCTAssertNil(viewModel.currentUserID)
    }
    
    // MARK: - Load Data Tests
    
    func testLoadDataSuccess() async {
        // Given
        let expectedMembers = [
            TeamMember(id: "1", userID: "user1", name: "Admin User", email: "admin@example.com", role: .admin, status: .active, isCurrentUser: true),
            TeamMember(id: "2", userID: "user2", name: "Editor User", email: "editor@example.com", role: .editor, status: .active)
        ]
        let expectedInvitations = [
            TeamInvitation(id: "invite1", email: "new@example.com", role: .member, status: .pending, invitedBy: "Admin User", invitedAt: Date())
        ]
        
        mockTeamService.teamMembers = expectedMembers
        mockTeamService.pendingInvitations = expectedInvitations
        
        // When
        await viewModel.loadData()
        
        // Then
        XCTAssertEqual(viewModel.teamMembers.count, 2)
        XCTAssertEqual(viewModel.pendingInvitations.count, 1)
        XCTAssertEqual(viewModel.currentUserID, "user1")
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.error)
    }
    
    func testLoadDataFailure() async {
        // Given
        mockTeamService.shouldFail = true
        
        // When
        await viewModel.loadData()
        
        // Then
        XCTAssertTrue(viewModel.teamMembers.isEmpty)
        XCTAssertTrue(viewModel.pendingInvitations.isEmpty)
        XCTAssertNotNil(viewModel.error)
    }
    
    // MARK: - Update Role Tests
    
    func testUpdateRoleSuccess() async {
        // Given
        let member = TeamMember(id: "2", userID: "user2", name: "Editor", email: "editor@example.com", role: .editor, status: .active)
        mockTeamService.teamMembers = [
            TeamMember(id: "1", userID: "user1", name: "Admin", email: "admin@example.com", role: .admin, status: .active, isCurrentUser: true),
            member
        ]
        
        // When
        do {
            try await viewModel.updateRole(for: member, to: .admin)
            
            // Then
            XCTAssertEqual(viewModel.teamMembers.first(where: { $0.id == "2" })?.role, .admin)
        } catch {
            XCTFail("Update role should not throw error")
        }
    }
    
    func testUpdateRoleUnauthorized() async {
        // Given
        let member = TeamMember(id: "1", userID: "user1", name: "Admin", email: "admin@example.com", role: .admin, status: .active, isCurrentUser: true)
        mockTeamService.teamMembers = [member]
        
        // When
        do {
            try await viewModel.updateRole(for: member, to: .member)
            XCTFail("Should throw unauthorized error")
        } catch PermissionError.unauthorized {
            // Success
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Remove Member Tests
    
    func testRemoveMemberSuccess() async {
        // Given
        let memberToRemove = TeamMember(id: "2", userID: "user2", name: "Editor", email: "editor@example.com", role: .editor, status: .active)
        mockTeamService.teamMembers = [
            TeamMember(id: "1", userID: "user1", name: "Admin", email: "admin@example.com", role: .admin, status: .active, isCurrentUser: true),
            memberToRemove
        ]
        
        // When
        do {
            try await viewModel.removeMember(memberToRemove)
            
            // Then
            XCTAssertEqual(viewModel.teamMembers.count, 1)
            XCTAssertFalse(viewModel.teamMembers.contains(where: { $0.id == "2" }))
        } catch {
            XCTFail("Remove member should not throw error")
        }
    }
    
    func testRemoveLastAdminFails() async {
        // Given
        let admin = TeamMember(id: "1", userID: "user1", name: "Admin", email: "admin@example.com", role: .admin, status: .active, isCurrentUser: true)
        mockTeamService.teamMembers = [admin]
        
        // When
        do {
            try await viewModel.removeMember(admin)
            XCTFail("Should not be able to remove last admin")
        } catch PermissionError.unauthorized {
            // Success
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Real-time Updates
    
    func testRealTimeUpdates() {
        // Given
        let expectation = expectation(description: "Team members should update")
        var updatedMembers: [TeamMember] = []
        
        viewModel.$teamMembers
            .dropFirst() // Skip initial empty value
            .sink { members in
                updatedMembers = members
                expectation.fulfill()
            }
            .store(in: &cancellables)
        
        // When
        NotificationCenter.default.post(name: .teamPermissionsDidChange, object: nil)
        
        // Then
        waitForExpectations(timeout: 1) { _ in
            XCTAssertEqual(updatedMembers.count, self.mockTeamService.teamMembers.count)
        }
    }
}

// MARK: - Mock Team Service

class MockTeamService: TeamServiceProtocol {
    var teamMembers: [TeamMember] = []
    var pendingInvitations: [TeamInvitation] = []
    var shouldFail = false
    
    func getCurrentUserID() async throws -> String {
        if shouldFail { throw NSError(domain: "Test", code: 1, userInfo: nil) }
        return "user1"
    }
    
    func fetchTeamMembers() async throws -> [TeamMember] {
        if shouldFail { throw NSError(domain: "Test", code: 1, userInfo: nil) }
        return teamMembers
    }
    
    func fetchPendingInvitations() async throws -> [TeamInvitation] {
        if shouldFail { throw NSError(domain: "Test", code: 1, userInfo: nil) }
        return pendingInvitations
    }
    
    func updateMemberRole(memberID: String, newRole: TeamRole) async throws {
        if shouldFail { throw NSError(domain: "Test", code: 1, userInfo: nil) }
        if let index = teamMembers.firstIndex(where: { $0.id == memberID }) {
            teamMembers[index].role = newRole
        }
    }
    
    func removeMember(memberID: String) async throws {
        if shouldFail { throw NSError(domain: "Test", code: 1, userInfo: nil) }
        teamMembers.removeAll { $0.id == memberID }
    }
    
    func resendInvitation(invitationID: String) async throws {
        if shouldFail { throw NSError(domain: "Test", code: 1, userInfo: nil) }
        // In a real implementation, this would trigger an email
    }
}
