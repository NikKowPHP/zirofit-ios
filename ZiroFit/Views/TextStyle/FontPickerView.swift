import SwiftUI
import Combine

struct FontPickerView: View {
    @Binding var selectedFontName: String
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var selectedCategory: FontCategory = .system
    @State private var fontSize: CGFloat = 24
    
    @StateObject private var fontManager = FontManager.shared
    
    private var filteredFonts: [String] {
        // Get fonts based on category
        let categoryFonts: [String]
        switch selectedCategory {
        case .recent:
            return fontManager.recentFonts
        case .favorites:
            return fontManager.favoriteFonts
        case .system:
            categoryFonts = fontManager.availableFonts.systemFonts
        case .rounded:
            categoryFonts = fontManager.availableFonts.roundedFonts
        case .monospaced:
            categoryFonts = fontManager.availableFonts.monospacedFonts
        case .serif:
            categoryFonts = fontManager.availableFonts.serifFonts
        case .custom:
            categoryFonts = fontManager.availableFonts.customFonts
        }
        
        // Filter by search text
        if searchText.isEmpty {
            return categoryFonts.sorted()
        } else {
            return categoryFonts.filter {
                $0.localizedCaseInsensitiveContains(searchText)
            }.sorted()
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Font size slider
                VStack(spacing: 8) {
                    Text("Aa")
                        .font(.custom(selectedFontName, size: fontSize))
                        .frame(height: 60)
                        .frame(maxWidth: .infinity)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    
                    Slider(value: $fontSize, in: 12...72, step: 1) {
                        Text("Size")
                    } minimumValueLabel: {
                        Text("A")
                    } maximumValueLabel: {
                        Text("A")
                            .font(.title3)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
                .background(Color(.secondarySystemBackground))
                
                // Category picker
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(FontCategory.allCases, id: \.self) { category in
                            Button(action: { selectedCategory = category }) {
                                VStack(spacing: 4) {
                                    Text(category.icon)
                                        .font(.system(size: 24))
                                    Text(category.displayName)
                                        .font(.caption2)
                                }
                                .frame(width: 60, height: 60)
                                .background(selectedCategory == category ? Color.accentColor.opacity(0.2) : Color(.systemGray6))
                                .cornerRadius(12)
                                .foregroundColor(selectedCategory == category ? .accentColor : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .background(Color(.systemBackground))
                .compositingGroup()
                .shadow(color: Color.black.opacity(0.05), radius: 2, y: 1)
                
                // Font list
                List {
                    ForEach(filteredFonts, id: \.self) { fontName in
                        Button(action: {
                            selectedFontName = fontName
                        }) {
                            HStack {
                                Text(fontName)
                                    .font(.custom(fontName, size: 16))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                
                                Spacer()
                                
                                HStack(spacing: 12) {
                                    if fontName == selectedFontName {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.accentColor)
                                    }
                                    
                                    Button(action: {
                                        withAnimation {
                                            fontManager.toggleFavorite(fontName)
                                        }
                                    }) {
                                        Image(systemName: fontManager.isFavorite(fontName) ? "star.fill" : "star")
                                            .foregroundColor(fontManager.isFavorite(fontName) ? .yellow : .secondary)
                                    }
                                    .buttonStyle(.plain)
                                    .frame(width: 30, height: 30)
                                    .contentShape(Rectangle())
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.vertical, 8)
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Choose Font")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellation) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
                
                ToolbarItem(placement: .principal) {
                    Text(selectedFontName)
                        .font(.headline)
                        .lineLimit(1)
                }
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always))
        }
    }
}

// MARK: - Font Categories

enum FontCategory: String, CaseIterable {
    case recent
    case favorites
    case system
    case rounded
    case monospaced
    case serif
    case custom
    
    var displayName: String {
        rawValue.capitalized
    }
    
    var icon: String {
        switch self {
        case .recent: return "clock"
        case .favorites: return "star"
        case .system: return "textformat"
        case .rounded: return "circle.lefthalf.filled"
        case .monospaced: return "number"
        case .serif: return "text.quote"
        case .custom: return "paintbrush"
        }
    }
}

// MARK: - Font Manager

class FontManager: ObservableObject {
    static let shared = FontManager()
    
    @Published private(set) var availableFonts: (systemFonts: [String], 
                                              roundedFonts: [String], 
                                              monospacedFonts: [String],
                                              serifFonts: [String],
                                              customFonts: [String]) = ([], [], [], [], [])
    
    @Published private(set) var recentFonts: [String] = [] {
        didSet {
            saveRecentFonts()
        }
    }
    
    @Published private(set) var favoriteFonts: [String] = [] {
        didSet {
            saveFavoriteFonts()
        }
    }
    
    private let maxRecentFonts = 10
    private let recentFontsKey = "recentFonts"
    private let favoriteFontsKey = "favoriteFonts"
    
    private init() {
        loadFonts()
        loadRecentFonts()
        loadFavoriteFonts()
    }
    
    private func loadFonts() {
        var systemFonts: [String] = []
        var roundedFonts: [String] = []
        var monospacedFonts: [String] = []
        var serifFonts: [String] = []
        var customFonts: [String] = []
        
        for familyName in UIFont.familyNames.sorted() {
            for fontName in UIFont.fontNames(forFamilyName: familyName) {
                let lowercasedName = fontName.lowercased()
                
                if lowercasedName.contains("rounded") {
                    roundedFonts.append(fontName)
                } else if lowercasedName.contains("mono") || lowercasedName.contains("courier") {
                    monospacedFonts.append(fontName)
                } else if lowercasedName.contains("serif") || lowercasedName.contains("times") || lowercasedName.contains("georgia") {
                    serifFonts.append(fontName)
                } else if familyName.lowercased() != "system" {
                    customFonts.append(fontName)
                } else {
                    systemFonts.append(fontName)
                }
            }
        }
        
        // Sort all font lists
        availableFonts = (
            systemFonts.sorted(),
            roundedFonts.sorted(),
            monospacedFonts.sorted(),
            serifFonts.sorted(),
            customFonts.sorted()
        )
    }
    
    // MARK: - Font Management
    
    func registerFonts(in bundle: Bundle = .main) {
        // Register custom fonts from the app bundle
        let fontExtensions = ["ttf", "otf"]
        
        for ext in fontExtensions {
            for url in Bundle.main.urls(forResourcesWithExtension: ext, subdirectory: nil) ?? [] {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
        
        // Reload fonts after registration
        loadFonts()
    }
    
    // MARK: - Recent Fonts
    
    func addRecentFont(_ fontName: String) {
        // Remove if already exists
        recentFonts.removeAll { $0 == fontName }
        
        // Add to beginning
        recentFonts.insert(fontName, at: 0)
        
        // Limit the number of recent fonts
        if recentFonts.count > maxRecentFonts {
            recentFonts = Array(recentFonts.prefix(maxRecentFonts))
        }
    }
    
    private func loadRecentFonts() {
        if let fonts = UserDefaults.standard.stringArray(forKey: recentFontsKey) {
            recentFonts = fonts
        }
    }
    
    private func saveRecentFonts() {
        UserDefaults.standard.set(recentFonts, forKey: recentFontsKey)
    }
    
    // MARK: - Favorite Fonts
    
    func toggleFavorite(_ fontName: String) {
        if isFavorite(fontName) {
            favoriteFonts.removeAll { $0 == fontName }
        } else {
            favoriteFonts.append(fontName)
        }
    }
    
    func isFavorite(_ fontName: String) -> Bool {
        favoriteFonts.contains(fontName)
    }
    
    private func loadFavoriteFonts() {
        if let fonts = UserDefaults.standard.stringArray(forKey: favoriteFontsKey) {
            favoriteFonts = fonts
        }
    }
    
    private func saveFavoriteFonts() {
        UserDefaults.standard.set(favoriteFonts, forKey: favoriteFontsKey)
    }
}

// MARK: - Preview

struct FontPickerView_Previews: PreviewProvider {
    static var previews: some View {
        FontPickerView(selectedFontName: .constant("Avenir"))
    }
}
