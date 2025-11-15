import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var syncService = SyncService.shared
    @StateObject private var viewModel = DashboardViewModel()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Welcome Section
                    welcomeSection
                    
                    // Quick Stats
                    quickStatsSection
                    
                    // Recent Activity
                    recentActivitySection
                    
                    // Quick Actions
                    quickActionsSection
                }
                .padding()
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    SyncIndicatorView()
                }
            }
            .refreshable {
                await syncService.sync()
                await viewModel.load(authService: authService)
            }
        }
        .task {
            await viewModel.load(authService: authService)
        }
        .alert("Dashboard Error", isPresented: .constant(viewModel.error != nil)) {
            Button("OK", role: .cancel) { viewModel.error = nil }
        } message: {
            Text(viewModel.error?.localizedDescription ?? "")
        }
    }
    
    private var welcomeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Welcome back,")
                .font(.title3)
                .foregroundColor(.secondary)
            
            if let user = authService.currentUser {
                Text("\(user.firstName ?? "") \(user.lastName ?? "")")
                    .font(.title)
                    .fontWeight(.bold)
            } else {
                Text("Trainer")
                    .font(.title)
                    .fontWeight(.bold)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
    
    private var quickStatsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Stats")
                .font(.headline)
            
            if viewModel.isLoading {
                SkeletonCardView(height: 110)
            } else {
                HStack(spacing: 12) {
                    StatCard(
                        value: "\(viewModel.activeClientCount)",
                        label: "Active Clients",
                        icon: "person.2.fill",
                        color: .blue
                    )
                    
                    StatCard(
                        value: "\(viewModel.sessionsThisWeek)",
                        label: "This Week",
                        icon: "calendar",
                        color: .green
                    )
                    
                    StatCard(
                        value: "\(viewModel.completedSessions)",
                        label: "Completed",
                        icon: "checkmark.circle.fill",
                        color: .orange
                    )
                }
            }
        }
    }
    
    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activity")
                .font(.headline)
            
            if viewModel.isLoading && viewModel.recentSessions.isEmpty {
                ProgressView("Loading activity...")
                    .padding(.vertical, 16)
            } else if viewModel.recentSessions.isEmpty {
                Text("No recent sessions yet.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(viewModel.recentSessions) { session in
                        HStack {
                            Image(systemName: session.sessionStatus == .completed ? "checkmark.circle.fill" : "clock.fill")
                                .foregroundColor(session.sessionStatus == .completed ? .green : .orange)
                            
                            VStack(alignment: .leading) {
                                Text(session.workoutTemplate?.name ?? "Workout")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(session.startDate.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(10)
                    }
                }
            }
        }
    }
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
            
            HStack(spacing: 12) {
                QuickActionButton(
                    title: "New Client",
                    icon: "person.badge.plus",
                    color: .blue
                ) {
                    // Action handled by parent
                }
                
                QuickActionButton(
                    title: "New Workout",
                    icon: "dumbbell.fill",
                    color: .green
                ) {
                    // Action handled by parent
                }
            }
        }
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(color.opacity(0.1))
            .foregroundColor(color)
            .cornerRadius(12)
        }
    }
}

struct DashboardView_Previews: PreviewProvider {
    static var previews: some View {
        DashboardView()
            .environmentObject(AuthService.shared)
    }
}

