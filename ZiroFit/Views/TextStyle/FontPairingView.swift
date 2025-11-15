import SwiftUI
import CloudKit

struct FontPairingView: View {
    @Binding var primaryFont: String
    @Binding var secondaryFont: String
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var pairingManager = FontPairingManager.shared
    @State private var previewText = "The quick brown fox jumps over the lazy dog"
    @State private var previewStyle: PreviewStyle = .paragraph
    @State private var showingShareSheet = false
    @State private var shareItem: ShareItem?
    @State private var syncStatus: SyncStatus = .idle
    
    @StateObject private var syncService = FontSyncService.shared
    @StateObject private var fontManager = FontPairingManager.shared
    @State private var selectedTab: Tab = .suggested
    @State private var showingCustomPair = false
    @State private var customPrimaryFont = ""
    @State private var customSecondaryFont = ""
    
    private var columns: [GridItem] {
        let count = UIDevice.current.userInterfaceIdiom == .pad ? 3 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 16), count: count)
    }
    
    enum Tab: String, CaseIterable {
        case suggested = "Suggested"
        case recent = "Recent"
        case saved = "Saved"
        case shared = "Shared"
        
        var systemImage: String {
            switch self {
            case .suggested: return "sparkles"
            case .recent: return "clock"
            case .saved: return "bookmark"
            case .shared: return "person.2"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Preview Section
                VStack(spacing: 8) {
                    HStack {
                        Text("Preview")
                            .font(.headline)
                        
                        Spacer()
                        
                        Picker("Style", selection: $previewStyle) {
                            ForEach(PreviewStyle.allCases, id: \.self) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .frame(width: 200)
                    }
                    .padding(.horizontal)
                    
                    TextField("Type to preview", text: $previewText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                    
                    // Sync status indicator
                    HStack {
                        if syncStatus == .syncing {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle())
                                .scaleEffect(0.8)
                            Text("Syncing...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else if let error = syncService.syncError {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundColor(.red)
                            Text("Sync error")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        
                        Spacer()
                        
                        if let lastSync = syncService.lastSyncDate {
                            Text("Updated \(lastSync.formatted(.relative(presentation: .named)))")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        
                        Button(action: {
                            syncStatus = .syncing
                            Task {
                                await syncService.sync(force: true)
                                syncStatus = .idle
                            }
                        }) {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption)
                        }
                        .disabled(syncStatus == .syncing)
                    }
                    .padding(.horizontal)
                    
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.systemBackground))
                            .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text(previewText)
                                .font(.custom(primaryFont, size: 24))
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                            
                            Text(previewText)
                                .font(.custom(secondaryFont, size: 16))
                                .foregroundColor(.secondary)
                                .lineLimit(3)
                                .minimumScaleFactor(0.8)
                        }
                        .padding()
                    }
                    .frame(height: 180)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
                .padding(.vertical, 12)
                .background(Color(.secondarySystemBackground))
                
                // Tabs
                HStack(spacing: 0) {
                    ForEach(Tab.allCases, id: \.self) { tab in
                        Button(action: { selectedTab = tab }) {
                            VStack(spacing: 6) {
                                Image(systemName: tab.systemImage)
                                Text(tab.rawValue)
                                    .font(.caption)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedTab == tab ? Color.accentColor.opacity(0.1) : Color.clear)
                            .foregroundColor(selectedTab == tab ? .accentColor : .secondary)
                        }
                    }
                }
                .background(Color(.tertiarySystemBackground))
                .compositingGroup()
                .shadow(color: Color.black.opacity(0.05), radius: 2, y: 1)
                
                // Content
                RefreshableScrollView(onRefresh: { done in
                    Task {
                        syncStatus = .syncing
                        await syncService.sync(force: true)
                        syncStatus = .idle
                        done()
                    }
                }) {
                    switch selectedTab {
                    case .suggested:
                        suggestedPairsView
                    case .recent:
                        pairsListView(pairs: pairingManager.recentPairs, emptyMessage: "No recent pairs")
                    case .saved:
                        pairsListView(pairs: pairingManager.savedPairs, emptyMessage: "No saved pairs")
                    }
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("Font Pairs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellation) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
                
                ToolbarItem(placement: .bottomBar) {
                    HStack {
                        Button(action: { showingCustomPair = true }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Custom")
                            }
                        }
                        
                        Spacer()
                        
                        Menu {
                            Button(action: { shareSelectedPair() }) {
                                Label("Share Pair", systemImage: "square.and.arrow.up")
                            }
                            
                            Button(action: {
                                syncStatus = .syncing
                                Task {
                                    await syncService.sync(force: true)
                                    syncStatus = .idle
                                }
                            }) {
                                Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .imageScale(.large)
                        }
                    }
                }
            }
            .sheet(isPresented: $showingCustomPair) {
                customPairView
            }
            .sheet(item: $shareItem) { item in
                ActivityViewController(activityItems: [item.pair], applicationActivities: nil)
            }
        }
    }
    
    // MARK: - Subviews
    
    private var suggestedPairsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // For current font
            if !pairingManager.recentPairs.isEmpty {
                Section(header: sectionHeader("Recommended for you")) {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(pairingManager.recentPairs.prefix(4)) { pair in
                            pairCard(pair)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            // Popular pairs
            Section(header: sectionHeader("Popular Pairs")) {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(FontPair.availablePairs.prefix(6)) { pair in
                        pairCard(pair)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
    
    private func pairsListView(pairs: [FontPair], emptyMessage: String) -> some View {
        Group {
            if pairs.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "textformat")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text(emptyMessage)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(pairs) { pair in
                        pairCard(pair)
                    }
                }
                .padding()
            }
        }
    }
    
    private func pairCard(_ pair: FontPair) -> some View {
        let isSaved = fontManager.savedPairs.contains(pair)
        let isShared = pair.recordID != nil
        
        return VStack(alignment: .leading, spacing: 8) {
            // Preview
            VStack(alignment: .leading, spacing: 6) {
                Text("Aa")
                    .font(.custom(pair.primaryFont, size: 22))
                
                Text("Aa")
                    .font(.custom(pair.secondaryFont, size: 16))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(.separator), lineWidth: 1)
            )
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    HStack(spacing: 4) {
                        Text(pair.name)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .lineLimit(1)
                        
                        if isShared {
                            Image(systemName: "person.2")
                                .font(.caption2)
                                .foregroundColor(.accentColor)
                        }
                    }
                    
                    Spacer()
                    
                    Menu {
                        Button(action: {
                            if isSaved {
                                fontManager.removePair(pair)
                            } else {
                                fontManager.savePair(pair)
                            }
                        }) {
                            Label(
                                isSaved ? "Remove from Saved" : "Save to My Pairs",
                                systemImage: isSaved ? "bookmark.slash" : "bookmark"
                            )
                        }
                        
                        if isShared {
                            Button(action: {
                                shareItem = ShareItem(pair: pair)
                            }) {
                                Label("Share Again", systemImage: "square.and.arrow.up")
                            }
                        }
                        
                        if isSaved {
                            Button(role: .destructive, action: {
                                fontManager.removePair(pair)
                            }) {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    } label: {
                        Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                            .foregroundColor(isSaved ? .accentColor : .secondary)
                    }
                    .buttonStyle(.plain)
                }
                
                Text(pair.description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            primaryFont = pair.primaryFont
            secondaryFont = pair.secondaryFont
            pairingManager.addRecentPair(pair)
        }
    }
    
    private var customPairView: some View {
        NavigationView {
            Form {
                Section(header: Text("Primary Font")) {
                    FontPickerRow(selectedFont: $customPrimaryFont, title: "Primary Font")
                }
                
                Section(header: Text("Secondary Font")) {
                    FontPickerRow(selectedFont: $customSecondaryFont, title: "Secondary Font")
                }
                
                Section(footer: Text("Both fonts must be available on your device")) {
                    Button("Create Pair") {
                        let pair = FontPair(
                            primaryFont: customPrimaryFont,
                            secondaryFont: customSecondaryFont,
                            name: "Custom Pair",
                            description: "Your custom font combination"
                        )
                        
                        if pair.isAvailable {
                            primaryFont = pair.primaryFont
                            secondaryFont = pair.secondaryFont
                            pairingManager.savePair(pair)
                            pairingManager.addRecentPair(pair)
                            showingCustomPair = false
                        }
                    }
                    .disabled(customPrimaryFont.isEmpty || customSecondaryFont.isEmpty || !FontPair(primaryFont: customPrimaryFont, secondaryFont: customSecondaryFont, name: "", description: "").isAvailable)
                }
            }
            .navigationTitle("Custom Pair")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellation) {
                    Button("Cancel") {
                        showingCustomPair = false
                    }
                }
            }
        }
    }
    
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Helper Views

struct FontPickerRow: View {
    @Binding var selectedFont: String
    let title: String
    @State private var showingFontPicker = false
    
    var body: some View {
        Button(action: { showingFontPicker = true }) {
            HStack {
                Text(title)
                Spacer()
                Text(selectedFont.isEmpty ? "Select Font" : selectedFont)
                    .foregroundColor(selectedFont.isEmpty ? .secondary : .primary)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .sheet(isPresented: $showingFontPicker) {
            FontPickerView(selectedFontName: $selectedFont)
        }
    }
}

// MARK: - Models

enum PreviewStyle: String, CaseIterable {
    case paragraph = "Paragraph"
    case heading = "Heading"
    case display = "Display"
    case button = "Button"
}

enum SyncStatus {
    case idle
    case syncing
}

struct ShareItem: Identifiable {
    let id = UUID()
    let pair: FontPair
}

// MARK: - Preview

struct FontPairingView_Previews: PreviewProvider {
    static var previews: some View {
        FontPairingView(
            primaryFont: .constant("Avenir-Black"),
            secondaryFont: .constant("Avenir-Book")
        )
    }
}
