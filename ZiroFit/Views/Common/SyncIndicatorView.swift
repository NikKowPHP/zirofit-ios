import SwiftUI

struct SyncIndicatorView: View {
    @StateObject private var syncService = SyncService.shared
    
    var body: some View {
        HStack(spacing: 8) {
            // Sync icon with animation when syncing
            if syncService.isSyncing {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(traitCollection: .current))
                    .scaleEffect(0.8)
            } else {
                Image(systemName: syncService.syncError == nil ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(syncService.syncError == nil ? .green : .orange)
            }
            
            // Last sync time or error message
            if let lastSyncDate = syncService.lastSyncDate, syncService.syncError == nil {
                Text(lastSyncTimeString(from: lastSyncDate))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else if let error = syncService.syncError {
                Text(error.localizedDescription)
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .lineLimit(1)
            }
            
            // Manual sync button
            Button(action: {
                Task { await syncService.sync(force: true) }
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
            }
            .disabled(syncService.isSyncing)
        }
        .padding(8)
        .background(Color(.systemBackground).opacity(0.9))
        .cornerRadius(8)
        .shadow(radius: 2)
        .padding()
        .onAppear {
            // Initial sync when the view appears
            Task { await syncService.sync() }
        }
    }
    
    private func lastSyncTimeString(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Synced \(formatter.localizedString(for: date, relativeTo: Date()))"
    }
}

// MARK: - Preview

struct SyncIndicatorView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // Synced state
            SyncIndicatorView()
                .previewDisplayName("Synced")
            
            // Syncing state
            let syncingService = SyncService.shared
            SyncIndicatorView()
                .environmentObject(syncingService)
                .task {
                    syncingService.isSyncing = true
                }
                .previewDisplayName("Syncing")
            
            // Error state
            let errorService = SyncService.shared
            SyncIndicatorView()
                .environmentObject(errorService)
                .task {
                    errorService.syncError = NSError(domain: "com.zirofit", code: 1, userInfo: [NSLocalizedDescriptionKey: "Sync failed"])
                }
                .previewDisplayName("Error")
        }
        .previewLayout(.sizeThatFits)
    }
}
