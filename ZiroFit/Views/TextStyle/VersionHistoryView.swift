import SwiftUI
import CloudKit

struct VersionHistoryView: View {
    @ObservedObject var viewModel: VersionHistoryViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showRestoreConfirmation = false
    @State private var versionToRestore: FontVersion?
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading && viewModel.versions.isEmpty {
                    ProgressView("Loading versions...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.versions.isEmpty {
                    emptyStateView
                } else {
                    versionList
                }
            }
            .navigationTitle("Version History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if viewModel.isLoading {
                        ProgressView()
                    }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .confirmationDialog(
                "Restore Version",
                isPresented: $showRestoreConfirmation,
                presenting: versionToRestore
            ) { version in
                Button("Restore This Version") {
                    Task { await restoreVersion(version) }
                }
                
                Button("Cancel", role: .cancel) {
                    versionToRestore = nil
                }
            } message: { version in
                Text("This will create a new version based on version \(version.versionNumber).")
            }
            .task {
                await viewModel.loadVersions()
            }
            .refreshable {
                await viewModel.refresh()
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Version History")
                .font(.headline)
            
            Text("When you make changes to this font, previous versions will appear here.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
    
    private var versionList: some View {
        List {
            Section("Current Version") {
                if let current = viewModel.currentVersion {
                    versionRow(version: current, isCurrent: true)
                }
            }
            
            if !viewModel.versions.isEmpty {
                Section("Previous Versions") {
                    ForEach(viewModel.versions) { version in
                        versionRow(version: version, isCurrent: false)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    Task { await deleteVersion(version) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                
                                Button {
                                    versionToRestore = version
                                    showRestoreConfirmation = true
                                } label: {
                                    Label("Restore", systemImage: "arrow.uturn.left")
                                }
                                .tint(.blue)
                            }
                    }
                }
            }
        }
        .listStyle(InsetGroupedListStyle())
    }
    
    private func versionRow(version: FontVersion, isCurrent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Version \(version.versionNumber)")
                    .font(.headline)
                
                if isCurrent {
                    Text("Current")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.2))
                        .foregroundColor(.accentColor)
                        .cornerRadius(4)
                }
                
                Spacer()
                
                Text(version.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if !version.changeDescription.isEmpty {
                Text(version.changeDescription)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            HStack {
                Image(systemName: "person.crop.circle")
                    .foregroundColor(.secondary)
                
                Text(version.authorName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let metadata = version.metadata["device"] as? String {
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(metadata)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 4)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
    
    // MARK: - Actions
    
    private func restoreVersion(_ version: FontVersion) async {
        do {
            try await viewModel.restoreVersion(version)
            // Show success message or update UI
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    private func deleteVersion(_ version: FontVersion) async {
        do {
            try await viewModel.deleteVersion(version)
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}

// MARK: - ViewModel

@MainActor
class VersionHistoryViewModel: ObservableObject {
    @Published var versions: [FontVersion] = []
    @Published var currentVersion: FontVersion?
    @Published var isLoading = false
    @Published var error: Error?
    
    private let fontID: String
    private let versionService = VersionHistoryService.shared
    
    init(fontID: String) {
        self.fontID = fontID
    }
    
    func loadVersions() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            await versionService.fetchVersions(for: fontID)
            
            // Set current version if available
            if let latest = versionService.versions.first {
                currentVersion = latest
                versions = Array(versionService.versions.dropFirst())
            } else {
                // Create initial version if none exists
                await createInitialVersion()
            }
        } catch {
            self.error = error
            print("Error loading versions: \(error.localizedDescription)")
        }
    }
    
    func refresh() async {
        await loadVersions()
    }
    
    func restoreVersion(_ version: FontVersion) async throws {
        let restoredVersion = try await versionService.restoreVersion(version)
        
        // Update local state
        currentVersion = restoredVersion
        versions.insert(restoredVersion, at: 0)
    }
    
    func deleteVersion(_ version: FontVersion) async throws {
        try await versionService.deleteVersion(version)
        
        // Update local state
        versions.removeAll { $0.id == version.id }
    }
    
    // MARK: - Private Methods
    
    private func createInitialVersion() async {
        // Create initial version if none exists
        let initialVersion = FontVersion(
            fontID: fontID,
            versionNumber: 1,
            fontName: "New Font",
            fontData: Data(),
            metadata: ["device": UIDevice.current.name],
            changeDescription: "Initial version",
            authorID: "current-user-id",
            authorName: UIDevice.current.name
        )
        
        do {
            let savedVersion = try await versionService.saveVersion(initialVersion)
            currentVersion = savedVersion
        } catch {
            self.error = error
        }
    }
}

// MARK: - Preview

struct VersionHistoryView_Previews: PreviewProvider {
    static var previews: some View {
        let viewModel = VersionHistoryViewModel(fontID: "preview-font")
        viewModel.currentVersion = .preview
        viewModel.versions = [
            .preview,
            .preview,
            .preview
        ]
        
        return VersionHistoryView(viewModel: viewModel)
    }
}
