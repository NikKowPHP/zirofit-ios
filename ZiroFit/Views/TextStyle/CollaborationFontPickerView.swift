import SwiftUI
import Combine
import CloudKit

struct CollaborationFontPickerView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var viewModel = CollaborationFontPickerViewModel()
    @State private var searchText = ""
    @State private var selectedCategory: FontCategory = .all
    @State private var showingTeamManagement = false
    @State private var showingPreviewOptions = false
    @State private var selectedPreviewStyle: PreviewStyle = .paragraph
    @State private var customPreviewText = ""
    
    // Collaboration state
    @State private var activeCollaborators: [Collaborator] = []
    @State private var showCollaboratorCursor = true
    
    // Animation state
    @State private var isRefreshing = false
    
    // For real-time updates
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search and filter bar
                VStack(spacing: 8) {
                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        
                        TextField("Search fonts...", text: $searchText)
                            .textFieldStyle(PlainTextFieldStyle())
                            .disableAutocorrection(true)
                            .onChange(of: searchText) { _ in
                                viewModel.searchFonts(with: searchText)
                            }
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                                viewModel.searchFonts(with: "")
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .padding(.horizontal)
                    
                    // Category filter
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(FontCategory.allCases, id: \.self) { category in
                                CategoryChip(
                                    category: category,
                                    isSelected: selectedCategory == category,
                                    action: {
                                        selectedCategory = category
                                        viewModel.filterFonts(by: category, searchText: searchText)
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 8)
                }
                .padding(.top, 8)
                .background(Color(.systemBackground))
                .compositingGroup()
                .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 2)
                
                // Collaborators bar
                if !activeCollaborators.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(activeCollaborators) { collaborator in
                                CollaboratorAvatar(collaborator: collaborator)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .frame(height: 44)
                    .background(Color(.secondarySystemBackground))
                }
                
                // Font grid
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 160), spacing: 16)
                    ], spacing: 16) {
                        ForEach(viewModel.filteredFonts) { font in
                            FontCard(
                                font: font,
                                isSelected: viewModel.selectedFont == font,
                                previewText: customPreviewText.isEmpty ? selectedPreviewStyle.sampleText : customPreviewText,
                                isBeingEditedBy: activeCollaborators.filter { $0.currentFont == font.name }.map { $0.name },
                                showCollaboratorCursor: showCollaboratorCursor
                            )
                            .onTapGesture {
                                viewModel.selectFont(font)
                                // Notify other collaborators
                                viewModel.notifyFontSelection(font)
                            }
                            .contextMenu {
                                Button(action: { viewModel.addToFavorites(font) }) {
                                    Label("Add to Favorites", systemImage: "star")
                                }
                                
                                Button(action: { viewModel.shareFont(font) }) {
                                    Label("Share Font", systemImage: "square.and.arrow.up")
                                }
                                
                                Divider()
                                
                                Button(role: .destructive, action: { viewModel.reportFont(font) }) {
                                    Label("Report Issue", systemImage: "exclamationmark.triangle")
                                }
                            }
                        }
                    }
                    .padding()
                    .animation(.spring(), value: viewModel.filteredFonts)
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("Fonts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        // Team button
                        Button(action: { showingTeamManagement = true }) {
                            Image(systemName: "person.2")
                                .overlay(activeCollaborators.isEmpty ? nil : 
                                    Text("\(activeCollaborators.count)")
                                        .font(.caption2.bold())
                                        .foregroundColor(.white)
                                        .frame(width: 16, height: 16)
                                        .background(Color.accentColor)
                                        .clipShape(Circle())
                                        .offset(x: 8, y: -8)
                                )
                        }
                        
                        // Preview options
                        Menu {
                            Picker("Preview Style", selection: $selectedPreviewStyle) {
                                ForEach(PreviewStyle.allCases, id: \.self) { style in
                                    Label(style.rawValue.capitalized, systemImage: style.icon)
                                }
                            }
                            
                            Button(action: { showingPreviewOptions = true }) {
                                Label("Custom Preview Text", systemImage: "text.quote")
                            }
                            
                            Divider()
                            
                            Toggle("Show Collaborator Cursors", isOn: $showCollaboratorCursor)
                        } label: {
                            Image(systemName: "textformat.size")
                        }
                        
                        // Done button
                        Button("Done") {
                            viewModel.completeSelection()
                            presentationMode.wrappedValue.dismiss()
                        }
                        .bold()
                    }
                }
            }
            .sheet(isPresented: $showingTeamManagement) {
                TeamManagementView()
            }
            .sheet(isPresented: $showingPreviewOptions) {
                NavigationView {
                    VStack {
                        TextEditor(text: $customPreviewText)
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(8)
                            .shadow(radius: 2)
                            .padding()
                        
                        Button("Reset to Default") {
                            customPreviewText = ""
                        }
                        .padding()
                        
                        Spacer()
                    }
                    .navigationTitle("Custom Preview")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Done") {
                                showingPreviewOptions = false
                            }
                        }
                    }
                }
            }
            .onAppear {
                viewModel.loadFonts()
                viewModel.startCollaboration()
            }
            .onDisappear {
                viewModel.leaveCollaboration()
            }
            .onReceive(timer) { _ in
                // Update collaborator status periodically
                viewModel.updateCollaborators()
            }
        }
    }
}

// MARK: - Supporting Views

private struct CategoryChip: View {
    let category: FontCategory
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(category.rawValue.capitalized)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.accentColor : Color(.systemGray5))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(15)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

private struct CollaboratorAvatar: View {
    let collaborator: Collaborator
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(collaborator.color)
                .frame(width: 24, height: 24)
                .overlay(
                    Text(collaborator.initials)
                        .font(.caption)
                        .foregroundColor(.white)
                )
            
            Text(collaborator.name.split(separator: " ").first ?? "")
                .font(.caption)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

private struct FontCard: View {
    let font: FontItem
    let isSelected: Bool
    let previewText: String
    let isBeingEditedBy: [String]
    let showCollaboratorCursor: Bool
    
    @State private var isHovering = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Font preview
            ZStack(alignment: .topTrailing) {
                Text(previewText)
                    .font(.custom(font.name, size: 16))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(3)
                    .padding()
                    .frame(height: 100)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.systemBackground))
                            .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 1)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                    )
                
                // Favorite indicator
                if font.isFavorite {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.8)))
                        .padding(4)
                }
                
                // Collaborator indicators
                if !isBeingEditedBy.isEmpty && showCollaboratorCursor {
                    VStack(alignment: .trailing, spacing: 4) {
                        ForEach(isBeingEditedBy, id: \.self) { name in
                            HStack(spacing: 4) {
                                Text(name.prefix(1).uppercased())
                                    .font(.caption2.bold())
                                    .foregroundColor(.white)
                                    .frame(width: 16, height: 16)
                                    .background(Color.blue)
                                    .clipShape(Circle())
                                
                                Text(name)
                                    .font(.caption2)
                                    .padding(4)
                                    .background(Color(.systemBackground).opacity(0.9))
                                    .cornerRadius(4)
                                    .shadow(radius: 1)
                            }
                        }
                    }
                    .padding(4)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            
            // Font name and actions
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(font.displayName)
                        .font(.subheadline)
                        .lineLimit(1)
                    
                    Text(font.category.rawValue.capitalized)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if font.isVariable {
                    Image(systemName: "slider.horizontal.3")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 4)
        }
        .padding(8)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .cornerRadius(12)
        .scaleEffect(isHovering ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

// MARK: - Enums and Models

enum FontCategory: String, CaseIterable {
    case all = "All"
    case serif = "Serif"
    case sansSerif = "Sans Serif"
    case display = "Display"
    case handwriting = "Handwriting"
    case monospace = "Monospace"
    case variable = "Variable"
    case myFonts = "My Fonts"
}

enum PreviewStyle: String, CaseIterable {
    case paragraph = "Paragraph"
    case heading = "Heading"
    case display = "Display"
    case button = "Button"
    
    var icon: String {
        switch self {
        case .paragraph: return "text.alignleft"
        case .heading: return "textformat.size.larger"
        case .display: return "textformat.size"
        case .button: return "rectangle.inset.filled.and.person.filled"
        }
    }
    
    var sampleText: String {
        switch self {
        case .paragraph:
            return "The quick brown fox jumps over the lazy dog. 1234567890"
        case .heading:
            return "Heading Style"
        case .display:
            return "DISPLAY"
        case .button:
            return "Button Text"
        }
    }
}

struct Collaborator: Identifiable {
    let id: String
    let name: String
    let email: String
    let color: Color
    let currentFont: String?
    
    var initials: String {
        name.split(separator: " ").map { $0.prefix(1).uppercased() }.joined()
    }
}

// MARK: - Preview

struct CollaborationFontPickerView_Previews: PreviewProvider {
    static var previews: some View {
        CollaborationFontPickerView()
    }
}
