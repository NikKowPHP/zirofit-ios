import SwiftUI
import WatermelonDB

struct ClientDetailView: View {
    @StateObject private var viewModel: ClientDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEditView = false
    @State private var showWorkoutHistory = false
    
    init(client: Client) {
        _viewModel = StateObject(wrappedValue: ClientDetailViewModel(client: client))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header with profile and stats
                headerView
                    .padding()
                    .background(Color(.systemGroupedBackground))
                
                // Stats cards
                statsView
                    .padding(.horizontal)
                    .offset(y: -20)
                
                // Client details
                detailsView
                    .padding()
                
                // Recent workouts
                recentWorkoutsView
                    .padding(.top, 8)
                
                Spacer()
            }
        }
        .navigationTitle("Client Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        viewModel.showDeleteConfirmation = true
                    } label: {
                        Label("Delete Client", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Delete Client", isPresented: $viewModel.showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    if await viewModel.deleteClient() {
                        dismiss()
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete this client? This action cannot be undone.")
        }
        .alert("Error", isPresented: .constant(viewModel.error != nil)) {
            Button("OK", role: .cancel) {
                viewModel.error = nil
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? "An unknown error occurred")
        }
        .task {
            await viewModel.loadData()
        }
        .sheet(isPresented: $showEditView) {
            NavigationView {
                EditClientView(viewModel: viewModel)
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(spacing: 16) {
            // Profile image
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Text(initials)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                
                // Status indicator
                Circle()
                    .fill(viewModel.statusColor)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Circle()
                            .stroke(Color(.systemBackground), lineWidth: 2)
                    )
                    .offset(x: 10, y: 10)
            }
            
            // Name and email
            VStack(spacing: 4) {
                if let user = viewModel.user {
                    Text(user.fullName)
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text(user.email)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                } else {
                    ProgressView()
                        .padding()
                }
            }
            
            // Status badge
            Text(viewModel.statusDisplayName.uppercased())
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(viewModel.statusColor.opacity(0.2))
                .foregroundColor(viewModel.statusColor)
                .cornerRadius(12)
        }
    }
    
    private var statsView: some View {
        HStack(spacing: 16) {
            // Workouts count
            StatCard(
                value: "\(viewModel.workoutCount)",
                label: "Workouts",
                icon: "flame.fill",
                color: .red
            )
            
            // Last workout
            StatCard(
                value: viewModel.lastWorkoutDate ?? "Never",
                label: "Last Workout",
                icon: "clock.fill",
                color: .blue
            )
        }
    }
    
    private var detailsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section header
            HStack {
                Text("Client Details")
                    .font(.headline)
                
                Spacer()
                
                Button(action: { showEditView = true }) {
                    Text("Edit")
                        .font(.subheadline)
                }
            }
            
            // Details grid
            VStack(spacing: 12) {
                if let user = viewModel.user {
                    DetailRow(icon: "envelope", label: "Email", value: user.email)
                    
                    if let phone = user.phone, !phone.isEmpty {
                        DetailRow(icon: "phone", label: "Phone", value: phone)
                    }
                    
                    if let birthday = user.birthDate {
                        DetailRow(
                            icon: "calendar",
                            label: "Birthday",
                            value: birthday.formatted(date: .long, time: .omitted)
                        )
                    }
                }
                
                if !viewModel.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Notes", systemImage: "note.text")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text(viewModel.notes)
                            .font(.body)
                            .padding(.leading, 24)
                            .padding(.top, 4)
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
        }
    }
    
    private var recentWorkoutsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Workouts")
                    .font(.headline)
                
                Spacer()
                
                if !viewModel.workoutSessions.isEmpty {
                    Button("View All") {
                        showWorkoutHistory = true
                    }
                    .font(.subheadline)
                }
            }
            .padding(.horizontal)
            
            if viewModel.workoutSessions.isEmpty {
                emptyWorkoutsView
            } else {
                ForEach(viewModel.workoutSessions.prefix(3)) { session in
                    WorkoutSessionRow(session: session)
                }
                .padding(.horizontal)
            }
        }
    }
    
    private var emptyWorkoutsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "dumbbell")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
                .opacity(0.5)
            
            Text("No Workouts Yet")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Button(action: {
                // TODO: Start new workout
            }) {
                Text("Start New Workout")
                    .font(.subheadline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private var initials: String {
        guard let name = viewModel.user?.fullName else { return "?" }
        let formatter = PersonNameComponentsFormatter()
        if let components = formatter.personNameComponents(from: name) {
            formatter.style = .abbreviated
            return formatter.string(from: components)
        }
        return String(name.prefix(2)).uppercased()
    }
}

// MARK: - Subcomponents

private struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .imageScale(.small)
                
                Text(label.uppercased())
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
            }
            
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

private struct DetailRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.subheadline)
            }
            
            Spacer()
        }
    }
}

private struct WorkoutSessionRow: View {
    let session: WorkoutSession
    
    var body: some View {
        NavigationLink(destination: WorkoutSessionView(session: session)) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.workoutTemplate?.name ?? "Workout")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    HStack(spacing: 12) {
                        Label(session.startTime.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        
                        Label(session.durationString, systemImage: "clock")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Preview

struct ClientDetailView_Previews: PreviewProvider {
    static var previews: some View {
        let client = Client(
            userId: "user123",
            trainerId: "trainer456",
            status: "active",
            notes: "Prefers morning workouts. Has a knee injury to be mindful of.",
            createdAt: Date().timeIntervalSince1970 - 86400 * 30,
            updatedAt: Date().timeIntervalSince1970
        )
        
        return NavigationView {
            ClientDetailView(client: client)
        }
    }
}
