import Foundation
import Combine
import CloudKit

@MainActor
class PermissionManagementViewModel: ObservableObject {
    @Published var teamMembers: [TeamMember] = []
    @Published var pendingInvitations: [TeamInvitation] = []
    @Published var isLoading = false
    @Published var error: Error?
    @Published var currentUserID: String?
    
    private let teamService: TeamServiceProtocol
    private var cancellables = Set<AnyCancellable>()
    
    // For real-time updates
    private let notificationCenter = NotificationCenter.default
    private var notificationObserver: NSObjectProtocol?
    
    init(teamService: TeamServiceProtocol = TeamService.shared) {
        self.teamService = teamService
        setupNotificationObserver()
    }
    
    deinit {
        if let observer = notificationObserver {
            notificationCenter.removeObserver(observer)
        }
    }
    
    // MARK: - Public Methods
    
    func loadData() {
        isLoading = true
        
        Task {
            do {
                // Load current user
                currentUserID = try await teamService.getCurrentUserID()
                
                // Load team members and invitations in parallel
                async let membersTask = teamService.fetchTeamMembers()
                async let invitationsTask = teamService.fetchPendingInvitations()
                
                let (members, invitations) = await (try membersTask, try invitationsTask)
                
                await MainActor.run {
                    self.teamMembers = members
                    self.pendingInvitations = invitations
                    self.isLoading = false
                }
                
            } catch {
                await MainActor.run {
                    self.error = error
                    self.isLoading = false
                }
            }
        }
    }
    
    func updateRole(for member: TeamMember, to newRole: TeamRole) async throws {
        // Check permissions
        guard hasPermissionToChangeRole(of: member, to: newRole) else {
            throw PermissionError.unauthorized
        }
        
        // Update role in the backend
        try await teamService.updateMemberRole(memberID: member.id, newRole: newRole)
        
        // Update local state
        if let index = teamMembers.firstIndex(where: { $0.id == member.id }) {
            teamMembers[index].role = newRole
        }
        
        // Notify about the change
        notificationCenter.post(name: .teamPermissionsDidChange, object: nil)
    }
    
    func removeMember(_ member: TeamMember) async throws {
        // Check permissions
        guard canRemoveMember(member) else {
            throw PermissionError.unauthorized
        }
        
        // Remove from backend
        try await teamService.removeMember(memberID: member.id)
        
        // Update local state
        teamMembers.removeAll { $0.id == member.id }
        
        // Notify about the change
        notificationCenter.post(name: .teamPermissionsDidChange, object: nil)
    }
    
    func resendInvitation(_ invitation: TeamInvitation) async throws {
        try await teamService.resendInvitation(invitationID: invitation.id)
    }
    
    // MARK: - Permission Checks
    
    private func hasPermissionToChangeRole(of member: TeamMember, to newRole: TeamRole) -> Bool {
        // Get current user's role
        guard let currentUserID = currentUserID,
              let currentUser = teamMembers.first(where: { $0.userID == currentUserID }) else {
            return false
        }
        
        // Only admins can change roles
        guard currentUser.role == .admin else { return false }
        
        // Can't change your own role (to prevent lockout)
        if member.userID == currentUserID { return false }
        
        // Can't promote someone to admin unless you're an admin
        if newRole == .admin && currentUser.role != .admin { return false }
        
        return true
    }
    
    private func canRemoveMember(_ member: TeamMember) -> Bool {
        // Get current user's role
        guard let currentUserID = currentUserID,
              let currentUser = teamMembers.first(where: { $0.userID == currentUserID }) else {
            return false
        }
        
        // Only admins can remove members
        guard currentUser.role == .admin else { return false }
        
        // Can't remove yourself (use leave team instead)
        if member.userID == currentUserID { return false }
        
        // Can't remove other admins unless you're the only admin
        if member.role == .admin {
            let adminCount = teamMembers.filter { $0.role == .admin }.count
            return adminCount > 1 // Can remove if there are other admins
        }
        
        return true
    }
    
    // MARK: - Real-time Updates
    
    private func setupNotificationObserver() {
        notificationObserver = notificationCenter.addObserver(
            forName: .teamPermissionsDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.loadData()
        }
    }
}

// MARK: - Protocol for Dependency Injection

protocol TeamServiceProtocol {
    func getCurrentUserID() async throws -> String
    func fetchTeamMembers() async throws -> [TeamMember]
    func fetchPendingInvitations() async throws -> [TeamInvitation]
    func updateMemberRole(memberID: String, newRole: TeamRole) async throws
    func removeMember(memberID: String) async throws
    func resendInvitation(invitationID: String) async throws
}

// MARK: - Extensions

extension TeamService: TeamServiceProtocol {
    func getCurrentUserID() async throws -> String {
        // Implementation depends on your auth system
        return try await container.userRecordID().recordName
    }
    
    func fetchTeamMembers() async throws -> [TeamMember] {
        // Implementation to fetch team members
        return []
    }
    
    func fetchPendingInvitations() async throws -> [TeamInvitation] {
        // Implementation to fetch pending invitations
        return []
    }
    
    func updateMemberRole(memberID: String, newRole: TeamRole) async throws {
        // Implementation to update member role
    }
    
    func removeMember(memberID: String) async throws {
        // Implementation to remove member
    }
    
    func resendInvitation(invitationID: String) async throws {
        // Implementation to resend invitation
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let teamPermissionsDidChange = Notification.Name("teamPermissionsDidChange")
}

// MARK: - Error Types

enum PermissionError: LocalizedError {
    case unauthorized
    
    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "You don't have permission to perform this action."
        }
    }
}

// MARK: - Preview Helpers

#if DEBUG
class MockTeamService: TeamServiceProtocol {
    var teamMembers: [TeamMember] = [
        TeamMember(
            id: "1",
            userID: "user1",
            name: "John Doe",
            email: "john@example.com",
            role: .admin,
            status: .active,
            isCurrentUser: true
        ),
        TeamMember(
            id: "2",
            userID: "user2",
            name: "Jane Smith",
            email: "jane@example.com",
            role: .editor,
            status: .active
        )
    ]
    
    var pendingInvitations: [TeamInvitation] = [
        TeamInvitation(
            id: "invite1",
            email: "new@example.com",
            role: .member,
            status: .pending,
            invitedBy: "John Doe",
            invitedAt: Date().addingTimeInterval(-86400) // 1 day ago
        )
    ]
    
    func getCurrentUserID() async throws -> String {
        return "user1"
    }
    
    func fetchTeamMembers() async throws -> [TeamMember] {
        return teamMembers
    }
    
    func fetchPendingInvitations() async throws -> [TeamInvitation] {
        return pendingInvitations
    }
    
    func updateMemberRole(memberID: String, newRole: TeamRole) async throws {
        if let index = teamMembers.firstIndex(where: { $0.id == memberID }) {
            teamMembers[index].role = newRole
        }
    }
    
    func removeMember(memberID: String) async throws {
        teamMembers.removeAll { $0.id == memberID }
    }
    
    func resendInvitation(invitationID: String) async throws {
        // In a real app, this would trigger an email
        print("Resending invitation \(invitationID)")
    }
}

struct PermissionManagementView_Previews: PreviewProvider {
    static var previews: some View {
        let viewModel = PermissionManagementViewModel(teamService: MockTeamService())
        PermissionManagementView()
            .environmentObject(viewModel)
    }
}
#endif
