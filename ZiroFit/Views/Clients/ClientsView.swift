import SwiftUI
import WatermelonDB

struct ClientsView: View {
    @EnvironmentObject private var authService: AuthService
    @StateObject private var viewModel = ClientsViewModel()
    @State private var showingAddClient = false
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading && viewModel.clients.isEmpty {
                    ProgressView("Loading clients...")
                } else if viewModel.clients.isEmpty {
                    emptyStateView
                } else {
                    clientListView
                }
            }
            .navigationTitle("Clients")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddClient = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search clients")
            .refreshable {
                await viewModel.refresh()
            }
            .sheet(isPresented: $showingAddClient) {
                AddClientView()
            }
            .alert("Error", isPresented: .constant(viewModel.error != nil), actions: {
                Button("OK", role: .cancel) {
                    viewModel.error = nil
                }
            }, message: {
                Text(viewModel.error?.localizedDescription ?? "")
            })
        }
        .task {
            await viewModel.setup(authService: authService)
        }
    }
    
    // MARK: - Subviews
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Clients Yet")
                .font(.title2)
                .fontWeight(.medium)
            
            Text("Add your first client to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button(action: { showingAddClient = true }) {
                Label("Add Client", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .padding()
                    .frame(maxWidth: 200)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.top, 8)
        }
    }
    
    private var clientListView: some View {
        List {
            ForEach(filteredClients) { client in
                NavigationLink(destination: ClientDetailView(client: client)) {
                    ClientRow(client: client)
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        Task { await viewModel.deleteClient(client) }
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private var filteredClients: [Client] {
        if searchText.isEmpty {
            return viewModel.clients
        }
        
        return viewModel.clients.filter { client in
            client.user?.fullName.localizedCaseInsensitiveContains(searchText) == true ||
            client.user?.email.localizedCaseInsensitiveContains(searchText) == true
        }
    }
}

// MARK: - Client Row View

private struct ClientRow: View {
    let client: Client
    @State private var user: User?
    
    var body: some View {
        HStack(spacing: 12) {
            // Profile image placeholder
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 44, height: 44)
                
                Text(initials)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user?.fullName ?? "Loading...")
                    .font(.headline)
                
                if let email = user?.email {
                    Text(email)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Status indicator
            Circle()
                .fill(client.isActive ? Color.green : Color.gray)
                .frame(width: 10, height: 10)
        }
        .padding(.vertical, 4)
        .task {
            user = try? await client.user.fetch()
        }
    }
    
    private var initials: String {
        guard let name = user?.fullName else { return "?" }
        let formatter = PersonNameComponentsFormatter()
        if let components = formatter.personNameComponents(from: name) {
            formatter.style = .abbreviated
            return formatter.string(from: components)
        }
        return String(name.prefix(2)).uppercased()
    }
}

// MARK: - Preview

struct ClientsView_Previews: PreviewProvider {
    static var previews: some View {
        let authService = AuthService()
        return ClientsView()
            .environmentObject(authService)
    }
}
