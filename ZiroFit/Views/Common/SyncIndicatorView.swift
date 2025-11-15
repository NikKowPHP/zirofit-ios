import SwiftUI

struct SyncIndicatorView: View {
    @ObservedObject private var syncService = SyncService.shared
    
    var body: some View {
        HStack(spacing: 10) {
            statusIcon
            
            VStack(alignment: .leading, spacing: 2) {
                Text(statusText)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                if let detail = detailText {
                    Text(detail)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer(minLength: 4)
            
            Button(action: {
                Task { await syncService.sync(force: true) }
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
            }
            .disabled(syncService.isSyncing)
            .padding(.leading, 4)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.1), radius: 6, x: 0, y: 2)
        .onAppear {
            Task { await syncService.sync() }
        }
    }
    
    private var statusIcon: some View {
        Group {
            if syncService.isSyncing {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
            } else if let _ = syncService.syncError {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
            } else if !syncService.isOnline {
                Image(systemName: "wifi.slash")
                    .foregroundColor(.gray)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
    }
    
    private var statusText: String {
        if syncService.isSyncing {
            return "Syncing..."
        } else if !syncService.isOnline {
            return "Offline"
        } else if syncService.pendingOperationCount > 0 {
            return "Pending sync"
        } else {
            return "Up to date"
        }
    }
    
    private var detailText: String? {
        if syncService.isSyncing {
            return "Please keep the app open"
        }
        
        if let error = syncService.syncError {
            return error.localizedDescription
        }
        
        if !syncService.isOnline {
            return "Changes will sync automatically when online"
        }
        
        if syncService.pendingOperationCount > 0 {
            return "\(syncService.pendingOperationCount) change(s) queued"
        }
        
        if let lastSyncDate = syncService.lastSyncDate {
            return lastSyncTimeString(from: lastSyncDate)
        }
        
        return "Waiting for first sync"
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
