import SwiftUI
import CloudKit

struct SyncStatusView: View {
    @ObservedObject private var presetManager = TextStylePresetManager.shared
    @State private var isSyncing = false
    @State private var lastSyncDate: Date? = UserDefaults.standard.object(forKey: "lastCloudSyncDate") as? Date
    @State private var syncError: String?
    
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    
    var body: some View {
        HStack(spacing: 8) {
            if isSyncing {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
                    .scaleEffect(0.8)
                
                Text("Syncing...")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else if let error = syncError {
                Image(systemName: "exclamationmark.icloud")
                    .foregroundColor(.red)
                    .imageScale(.small)
                
                Text("Sync Error")
                    .font(.caption2)
                    .foregroundColor(.red)
                    .onTapGesture {
                        syncError = nil
                        presetManager.syncWithCloud()
                    }
            } else if let lastSync = lastSyncDate {
                Image(systemName: "checkmark.icloud")
                    .foregroundColor(.accentColor)
                    .imageScale(.small)
                
                Text("Synced \(lastSync.timeAgo())")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                Image(systemName: "icloud.slash")
                    .foregroundColor(.orange)
                    .imageScale(.small)
                
                Text("Not Synced")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            if !isSyncing {
                Button(action: {
                    presetManager.syncWithCloud()
                }) {
                    Image(systemName: "arrow.clockwise")
                        .imageScale(.small)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .onReceive(NotificationCenter.default.publisher(for: .textStylePresetsDidSync)) { _ in
            isSyncing = false
            lastSyncDate = Date()
            syncError = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
            presetManager.syncWithCloud()
        }
        .onAppear {
            // Initial sync check
            presetManager.syncWithCloud()
        }
        .onReceive(timer) { _ in
            // Periodic sync check
            if !isSyncing && syncError == nil {
                presetManager.syncWithCloud()
            }
        }
    }
}

// MARK: - Helper Extensions

extension Date {
    func timeAgo() -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}
// MARK: - Preview

struct SyncStatusView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            SyncStatusView()
            
            SyncStatusView(isSyncing: true)
            
            SyncStatusView(syncError: "Connection failed")
            
            SyncStatusView(lastSyncDate: Date().addingTimeInterval(-3600)) // 1 hour ago
        }
        .padding()
        .previewLayout(.sizeThatFits)
    }
}
