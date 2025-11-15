import CloudKit
import Combine

class TeamService: ObservableObject {
    static let shared = TeamService()
    
    private let container = CKContainer(identifier: "iCloud.com.ziro.fit")
    private let database = CKContainer(identifier: "iCloud.com.ziro.fit").sharedCloudDatabase
    
    // Record Types
    private let teamRecordType = "Team"
    private let teamMemberRecordType = "TeamMember"
    
    // Published Properties
    @Published var currentTeam: Team?
    @Published var teamMembers: [TeamMember] = []
    @Published var invitations: [TeamInvitation] = []
    @Published var isLoading = false
    @Published var error: Error?
    
    private init() {
        // Load cached data
        loadCachedData()
        // Fetch fresh data
        Task { await fetchTeamData() }
    }
    
    // MARK: - Public Methods
    
    @MainActor
    func fetchTeamData() async {
        guard !isLoading else { return }
        isLoading = true
        error = nil
        
        do {
            // Fetch user's team
            if let teamRecord = try await fetchUserTeam() {
                currentTeam = Team(from: teamRecord)
                try await fetchTeamMembers(teamID: teamRecord.recordID)
            }
            
            // Fetch pending invitations
            invitations = try await fetchPendingInvitations()
            
            // Save to cache
            saveToCache()
            
        } catch {
            self.error = error
            print("Failed to fetch team data: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    @MainActor
    func createTeam(name: String) async throws -> Team {
        let record = CKRecord(recordType: teamRecordType)
        record["name"] = name
        
        // Add current user as admin
        let userRecord = try await container.userRecordID()
        let memberRecord = CKRecord(recordType: teamMemberRecordType)
        memberRecord["user"] = CKRecord.Reference(recordID: userRecord, action: .none)
        memberRecord["role"] = "admin"
        memberRecord["team"] = CKRecord.Reference(recordID: record.recordID, action: .deleteSelf)
        
        // Save both records in a single transaction
        let (savedTeam, _) = try await database.modifyRecords(
            saving: [record, memberRecord],
            deleting: []
        )
        
        guard let teamRecord = savedTeam.first?.1.get() else {
            throw NSError(domain: "TeamError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create team"])
        }
        
        let team = Team(from: teamRecord)
        currentTeam = team
        return team
    }
    
    @MainActor
    func inviteUser(email: String, role: TeamRole) async throws {
        guard let team = currentTeam else {
            throw NSError(domain: "TeamError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No team selected"])
        }
        
        // Check if user exists
        let predicate = NSPredicate(format: "email == %@", email)
        let query = CKQuery(recordType: "User", predicate: predicate)
        
        let (matchResults, _) = try await container.publicCloudDatabase.records(matching: query)
        
        guard let userRecord = matchResults.first?.1.get() else {
            // User doesn't exist, send email invitation
            try await sendEmailInvitation(email: email, teamID: team.id, role: role)
            return
        }
        
        // User exists, create team member record
        let memberRecord = CKRecord(recordType: teamMemberRecordType)
        memberRecord["user"] = CKRecord.Reference(recordID: userRecord.recordID, action: .none)
        memberRecord["team"] = CKRecord.Reference(recordID: CKRecord.ID(recordName: team.id), action: .deleteSelf)
        memberRecord["role"] = role.rawValue
        memberRecord["status"] = "pending"
        
        _ = try await database.save(memberRecord)
        
        // Add to local invitations
        let invitation = TeamInvitation(
            id: memberRecord.recordID.recordName,
            teamID: team.id,
            teamName: team.name,
            email: email,
            role: role,
            status: .pending
        )
        invitations.append(invitation)
    }
    
    @MainActor
    func respondToInvitation(_ invitation: TeamInvitation, accept: Bool) async throws {
        let recordID = CKRecord.ID(recordName: invitation.id)
        
        if accept {
            // Update status to accepted
            let record = try await database.record(for: recordID)
            record["status"] = "accepted"
            _ = try await database.save(record)
            
            // Add to current team if needed
            if currentTeam?.id == invitation.teamID {
                let member = TeamMember(
                    id: invitation.id,
                    userID: "", // Will be updated in next sync
                    name: invitation.email,
                    email: invitation.email,
                    role: invitation.role,
                    status: .active
                )
                teamMembers.append(member)
            }
        } else {
            // Delete the invitation
            try await database.deleteRecord(withID: recordID)
        }
        
        // Update local state
        invitations.removeAll { $0.id == invitation.id }
    }
    
    // MARK: - Private Methods
    
    private func fetchUserTeam() async throws -> CKRecord? {
        // First try to find user's team membership
        let userRecordID = try await container.userRecordID()
        let predicate = NSPredicate(format: "user == %@", CKRecord.Reference(recordID: userRecordID, action: .none))
        let query = CKQuery(recordType: teamMemberRecordType, predicate: predicate)
        
        let (matchResults, _) = try await database.records(matching: query)
        
        guard let memberRecord = try matchResults.first?.1.get() else {
            return nil // User is not in any team
        }
        
        guard let teamReference = memberRecord["team"] as? CKRecord.Reference else {
            throw NSError(domain: "TeamError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid team reference"])
        }
        
        return try await database.record(for: teamReference.recordID)
    }
    
    private func fetchTeamMembers(teamID: CKRecord.ID) async throws {
        let predicate = NSPredicate(format: "team == %@", CKRecord.Reference(recordID: teamID, action: .none))
        let query = CKQuery(recordType: teamMemberRecordType, predicate: predicate)
        
        let (matchResults, _) = try await database.records(matching: query)
        
        var members: [TeamMember] = []
        for result in matchResults {
            let record = try result.1.get()
            if let member = TeamMember(from: record) {
                members.append(member)
            }
        }
        
        await MainActor.run {
            self.teamMembers = members
        }
    }
    
    private func fetchPendingInvitations() async throws -> [TeamInvitation] {
        let userRecordID = try await container.userRecordID()
        let predicate = NSPredicate(format: "user == %@ AND status == %@", 
                                  CKRecord.Reference(recordID: userRecordID, action: .none), "pending")
        let query = CKQuery(recordType: teamMemberRecordType, predicate: predicate)
        
        let (matchResults, _) = try await database.records(matching: query)
        
        return matchResults.compactMap { result in
            guard let record = try? result.1.get(),
                  let teamReference = record["team"] as? CKRecord.Reference else {
                return nil
            }
            
            return TeamInvitation(
                id: record.recordID.recordName,
                teamID: teamReference.recordID.recordName,
                teamName: record["teamName"] as? String ?? "Team",
                email: record["userEmail"] as? String ?? "",
                role: TeamRole(rawValue: record["role"] as? String ?? "member") ?? .member,
                status: .pending
            )
        }
    }
    
    private func sendEmailInvitation(email: String, teamID: String, role: TeamRole) async throws {
        // In a real app, you would send an email with a deep link
        // This is a simplified version that just creates a local invitation
        let invitation = TeamInvitation(
            id: UUID().uuidString,
            teamID: teamID,
            teamName: currentTeam?.name ?? "Team",
            email: email,
            role: role,
            status: .pending
        )
        
        await MainActor.run {
            self.invitations.append(invitation)
        }
    }
    
    // MARK: - Cache Management
    
    private func saveToCache() {
        // Save current team and members to UserDefaults
        if let team = currentTeam {
            let data = try? JSONEncoder().encode(team)
            UserDefaults.standard.set(data, forKey: "currentTeam")
        }
        
        let membersData = try? JSONEncoder().encode(teamMembers)
        UserDefaults.standard.set(membersData, forKey: "teamMembers")
    }
    
    private func loadCachedData() {
        if let teamData = UserDefaults.standard.data(forKey: "currentTeam"),
           let team = try? JSONDecoder().decode(Team.self, from: teamData) {
            self.currentTeam = team
        }
        
        if let membersData = UserDefaults.standard.data(forKey: "teamMembers"),
           let members = try? JSONDecoder().decode([TeamMember].self, from: membersData) {
            self.teamMembers = members
        }
    }
}

// MARK: - Models

struct Team: Identifiable, Codable {
    let id: String
    let name: String
    let createdAt: Date
    
    init(from record: CKRecord) {
        self.id = record.recordID.recordName
        self.name = record["name"] as? String ?? "Unnamed Team"
        self.createdAt = record.creationDate ?? Date()
    }
}

struct TeamMember: Identifiable, Codable {
    let id: String
    let userID: String
    let name: String
    let email: String
    let role: TeamRole
    let status: TeamMemberStatus
    
    init?(from record: CKRecord) {
        guard let userReference = record["user"] as? CKRecord.Reference else { return nil }
        
        self.id = record.recordID.recordName
        self.userID = userReference.recordID.recordName
        self.name = record["displayName"] as? String ?? ""
        self.email = record["email"] as? String ?? ""
        self.role = TeamRole(rawValue: record["role"] as? String ?? "member") ?? .member
        self.status = TeamMemberStatus(rawValue: record["status"] as? String ?? "active") ?? .active
    }
}

struct TeamInvitation: Identifiable, Codable {
    let id: String
    let teamID: String
    let teamName: String
    let email: String
    let role: TeamRole
    var status: TeamInvitationStatus
}

enum TeamRole: String, Codable, CaseIterable {
    case admin = "admin"
    case editor = "editor"
    case member = "member"
    
    var displayName: String {
        switch self {
        case .admin: return "Admin"
        case .editor: return "Editor"
        case .member: return "Member"
        }
    }
}

enum TeamMemberStatus: String, Codable {
    case active = "active"
    case pending = "pending"
    case suspended = "suspended"
}

enum TeamInvitationStatus: String, Codable {
    case pending = "pending"
    case accepted = "accepted"
    case rejected = "rejected"
    case expired = "expired"
}
