import SwiftUI
import Combine
import CloudKit

@MainActor
class CollaborationFontPickerViewModel: ObservableObject {
    // Published properties
    @Published var allFonts: [FontItem] = []
    @Published var filteredFonts: [FontItem] = []
    @Published var selectedFont: FontItem?
    @Published var isLoading = false
    @Published var error: Error?
    @Published var activeCollaborators: [Collaborator] = []
    
    // Services
    private let teamService = TeamService.shared
    private let fontService = FontService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // Collaboration state
    private var collaborationSession: CollaborationSession?
    private let collaborationService = CollaborationService.shared
    
    // MARK: - Initialization
    
    init() {
        setupSubscriptions()
    }
    
    // MARK: - Public Methods
    
    func loadFonts() {
        isLoading = true
        
        Task {
            do {
                // Load system fonts
                let systemFonts = await FontManager.shared.loadSystemFonts()
                
                // Load custom fonts
                let customFonts = await FontManager.shared.loadCustomFonts()
                
                // Combine and sort
                var fonts = systemFonts + customFonts
                fonts.sort { $0.displayName < $1.displayName }
                
                // Update UI on main thread
                await MainActor.run {
                    self.allFonts = fonts
                    self.filteredFonts = fonts
                    self.isLoading = false
                }
                
                // Load favorites
                await loadFavorites()
                
            } catch {
                await MainActor.run {
                    self.error = error
                    self.isLoading = false
                }
            }
        }
    }
    
    func searchFonts(with query: String) {
        if query.isEmpty {
            filteredFonts = allFonts
        } else {
            let query = query.lowercased()
            filteredFonts = allFonts.filter {
                $0.displayName.lowercased().contains(query) ||
                $0.familyName.lowercased().contains(query) ||
                $0.category.rawValue.lowercased().contains(query)
            }
        }
    }
    
    func filterFonts(by category: FontCategory, searchText: String) {
        var filtered = allFonts
        
        // Apply category filter
        if category != .all {
            filtered = filtered.filter { $0.category == category }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            filtered = filtered.filter {
                $0.displayName.lowercased().contains(query) ||
                $0.familyName.lowercased().contains(query)
            }
        }
        
        filteredFonts = filtered
    }
    
    func selectFont(_ font: FontItem) {
        selectedFont = font
        
        // Notify collaborators about the selection
        collaborationService.notifyFontSelection(font)
        
        // Track recently used font
        FontManager.shared.addToRecentlyUsed(font)
    }
    
    func addToFavorites(_ font: FontItem) {
        FontManager.shared.toggleFavorite(font)
        
        // Update the local state
        if let index = allFonts.firstIndex(where: { $0.id == font.id }) {
            allFonts[index].isFavorite.toggle()
            
            // Update filtered fonts if needed
            if let filteredIndex = filteredFonts.firstIndex(where: { $0.id == font.id }) {
                filteredFonts[filteredIndex].isFavorite.toggle()
            }
        }
    }
    
    func shareFont(_ font: FontItem) {
        // Implementation for sharing font
        print("Sharing font: \(font.displayName)")
    }
    
    func reportFont(_ font: FontItem) {
        // Implementation for reporting issues with font
        print("Reporting font: \(font.displayName)")
    }
    
    func completeSelection() {
        // Save the selected font to user defaults
        if let selectedFont = selectedFont {
            UserDefaults.standard.set(selectedFont.name, forKey: "selectedFontName")
        }
    }
    
    // MARK: - Collaboration
    
    func startCollaboration() {
        // Start collaboration session
        collaborationSession = collaborationService.startSession()
        
        // Subscribe to collaboration events
        collaborationService.collaboratorsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] collaborators in
                self?.activeCollaborators = collaborators
            }
            .store(in: &cancellables)
    }
    
    func leaveCollaboration() {
        // End collaboration session
        collaborationService.leaveSession()
        collaborationSession = nil
        cancellables.removeAll()
    }
    
    func updateCollaborators() {
        // Refresh collaborator list
        collaborationService.refreshCollaborators()
    }
    
    func notifyFontSelection(_ font: FontItem) {
        // Notify other collaborators about font selection
        collaborationService.notifyFontSelection(font)
    }
    
    // MARK: - Private Methods
    
    private func setupSubscriptions() {
        // Subscribe to team changes
        teamService.$currentTeam
            .receive(on: DispatchQueue.main)
            .sink { [weak self] team in
                if team != nil {
                    // Team changed, update UI if needed
                    self?.objectWillChange.send()
                }
            }
            .store(in: &cancellables)
    }
    
    private func loadFavorites() async {
        let favorites = await FontManager.shared.getFavoriteFonts()
        
        await MainActor.run {
            // Update favorite status for all fonts
            for (index, font) in allFonts.enumerated() {
                allFonts[index].isFavorite = favorites.contains(where: { $0.id == font.id })
            }
            
            // Update filtered fonts
            if let searchText = searchText, !searchText.isEmpty {
                searchFonts(with: searchText)
            } else {
                filteredFonts = allFonts
            }
        }
    }
    
    // MARK: - Preview Helpers
    
    #if DEBUG
    static var preview: CollaborationFontPickerViewModel {
        let viewModel = CollaborationFontPickerViewModel()
        viewModel.allFonts = [
            FontItem("Avenir", category: .sansSerif, isVariable: true),
            FontItem("Georgia", category: .serif),
            FontItem("SF Mono", category: .monospace),
            FontItem("Snell Roundhand", category: .handwriting)
        ]
        viewModel.filteredFonts = viewModel.allFonts
        viewModel.activeCollaborators = [
            Collaborator(id: "1", name: "John Doe", email: "john@example.com", color: .blue, currentFont: "Avenir"),
            Collaborator(id: "2", name: "Jane Smith", email: "jane@example.com", color: .green, currentFont: "Georgia")
        ]
        return viewModel
    }
    #endif
}

// MARK: - Supporting Types

struct FontItem: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let familyName: String
    let displayName: String
    let category: FontCategory
    let isVariable: Bool
    var isFavorite: Bool = false
    
    init(_ name: String, familyName: String? = nil, category: FontCategory = .sansSerif, isVariable: Bool = false) {
        self.name = name
        self.familyName = familyName ?? name
        self.displayName = name
        self.category = category
        self.isVariable = isVariable
        self.id = "\(name).\(familyName ?? "").\(category.rawValue)"
    }
    
    static func == (lhs: FontItem, rhs: FontItem) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Services

class FontService {
    static let shared = FontService()
    private init() {}
    
    // Implementation for font management
}

class CollaborationService {
    static let shared = CollaborationService()
    private init() {}
    
    @Published var collaborators: [Collaborator] = []
    var collaboratorsPublisher: AnyPublisher<[Collaborator], Never> {
        $collaborators.eraseToAnyPublisher()
    }
    
    func startSession() -> CollaborationSession {
        // Implementation for starting a collaboration session
        return CollaborationSession()
    }
    
    func leaveSession() {
        // Implementation for leaving a collaboration session
    }
    
    func refreshCollaborators() {
        // Implementation for refreshing collaborator list
    }
    
    func notifyFontSelection(_ font: FontItem) {
        // Implementation for notifying about font selection
    }
}

class CollaborationSession {
    // Implementation for collaboration session
}

// MARK: - Font Manager

class FontManager {
    static let shared = FontManager()
    private init() {}
    
    private let favoritesKey = "favoriteFonts"
    private let recentKey = "recentFonts"
    
    func loadSystemFonts() async -> [FontItem] {
        // Implementation for loading system fonts
        return []
    }
    
    func loadCustomFonts() async -> [FontItem] {
        // Implementation for loading custom fonts
        return []
    }
    
    func getFavoriteFonts() async -> [FontItem] {
        // Implementation for getting favorite fonts
        return []
    }
    
    func toggleFavorite(_ font: FontItem) {
        // Implementation for toggling favorite status
    }
    
    func addToRecentlyUsed(_ font: FontItem) {
        // Implementation for tracking recently used fonts
    }
    
    func getRecentFonts() -> [FontItem] {
        // Implementation for getting recent fonts
        return []
    }
}
