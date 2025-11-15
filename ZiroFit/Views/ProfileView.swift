import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var syncService = SyncService.shared
    @State private var showSignOutConfirmation = false
    @State private var isSigningOut = false
    
    var body: some View {
        NavigationView {
            List {
                // Profile Section
                Section {
                    HStack(spacing: 16) {
                        // Profile Image
                        ZStack {
                            Circle()
                                .fill(Color.blue.opacity(0.1))
                                .frame(width: 64, height: 64)
                            
                            Text(initials)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            if let user = authService.currentUser {
                                Text("\(user.firstName ?? "") \(user.lastName ?? "")")
                                    .font(.headline)
                                
                                Text(user.email)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Text(user.role.capitalized)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundColor(.blue)
                                    .cornerRadius(4)
                            } else {
                                Text("Loading...")
                                    .font(.headline)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                // Sync Status Section
                Section(header: Text("Sync Status")) {
                    HStack {
                        Image(systemName: syncService.isOnline ? "wifi" : "wifi.slash")
                            .foregroundColor(syncService.isOnline ? .green : .red)
                        
                        Text(syncService.isOnline ? "Online" : "Offline")
                        
                        Spacer()
                        
                        if syncService.isSyncing {
                            ProgressView()
                        }
                    }
                    
                    if let lastSyncDate = syncService.lastSyncDate {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundColor(.secondary)
                            
                            Text("Last synced")
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            Text(formatDate(lastSyncDate))
                                .foregroundColor(.secondary)
                                .font(.subheadline)
                        }
                    }
                    
                    Button {
                        HapticFeedback.light.generate()
                        Task {
                            await syncService.sync(force: true)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("Sync Now")
                            Spacer()
                            if syncService.isSyncing {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(syncService.isSyncing || !syncService.isOnline)
                }
                
                // Settings Section
                Section(header: Text("Settings")) {
                    NavigationLink(destination: Text("Account Settings")) {
                        Label("Account", systemImage: "person.circle")
                    }
                    
                    NavigationLink(destination: Text("Notifications")) {
                        Label("Notifications", systemImage: "bell")
                    }
                    
                    NavigationLink(destination: Text("Privacy")) {
                        Label("Privacy", systemImage: "lock.shield")
                    }
                }
                
                // About Section
                Section(header: Text("About")) {
                    NavigationLink(destination: Text("Help & Support")) {
                        Label("Help & Support", systemImage: "questionmark.circle")
                    }
                    
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
                
                // Sign Out Section
                Section {
                    Button(role: .destructive) {
                        showSignOutConfirmation = true
                    } label: {
                        if isSigningOut {
                            HStack {
                                Spacer()
                                ProgressView()
                                Text("Signing out...")
                                    .padding(.leading, 8)
                                Spacer()
                            }
                        } else {
                            HStack {
                                Spacer()
                                Text("Sign Out")
                                Spacer()
                            }
                        }
                    }
                    .disabled(isSigningOut)
                }
            }
            .navigationTitle("Profile")
            .alert("Sign Out", isPresented: $showSignOutConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Sign Out", role: .destructive) {
                    signOut()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
    }
    
    private var initials: String {
        guard let user = authService.currentUser else { return "?" }
        let first = user.firstName?.prefix(1) ?? ""
        let last = user.lastName?.prefix(1) ?? ""
        return (first + last).uppercased()
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    private func signOut() {
        HapticFeedback.success.generate()
        isSigningOut = true
        
        Task {
            do {
                try await authService.signOut()
                // Navigation will be handled by ContentView observing authService.isAuthenticated
            } catch {
                HapticFeedback.error.generate()
                print("Error signing out: \(error)")
            }
            isSigningOut = false
        }
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView()
            .environmentObject(AuthService.shared)
    }
}

