import SwiftUI

/// Represents a pair of complementary fonts
struct FontPair: Identifiable, Codable, Equatable {
    let id = UUID()
    let primaryFont: String
    let secondaryFont: String
    let name: String
    let description: String
    
    static let defaultPairs: [FontPair] = [
        FontPair(
            primaryFont: "Avenir-Black",
            secondaryFont: "Avenir-Book",
            name: "Avenir Duo",
            description: "A clean and modern combination with strong contrast"
        ),
        FontPair(
            primaryFont: "Helvetica-Bold",
            secondaryFont: "Georgia",
            name: "Classic Pair",
            description: "Timeless combination of a sans-serif and serif"
        ),
        FontPair(
            primaryFont: "GillSans-Bold",
            secondaryFont: "Palatino",
            name: "Elegant Duo",
            description: "Sophisticated pairing for a refined look"
        ),
        FontPair(
            primaryFont: "Futura-Bold",
            secondaryFont: "Baskerville",
            name: "Modern Classic",
            description: "Bold and traditional, a perfect balance"
        ),
        FontPair(
            primaryFont: "SFProDisplay-Bold",
            secondaryFont: "SFProText-Regular",
            name: "SF Pro Family",
            description: "Consistent and professional system font pairing"
        )
    ]
    
    // Check if both fonts in the pair are available
    var isAvailable: Bool {
        let availableFonts = Set(UIFont.familyNames.flatMap { UIFont.fontNames(forFamilyName: $0) })
        return availableFonts.contains(primaryFont) && availableFonts.contains(secondaryFont)
    }
    
    // Get only the available font pairs
    static var availablePairs: [FontPair] {
        defaultPairs.filter { $0.isAvailable }
    }
    
    // Get a random font pair
    static var random: FontPair? {
        availablePairs.randomElement()
    }
    
    // Find a pair that includes a specific font
    static func pairs(including fontName: String) -> [FontPair] {
        availablePairs.filter {
            $0.primaryFont == fontName || $0.secondaryFont == fontName
        }
    }
}

/// Manages user's saved font pairs and recent combinations
class FontPairingManager: ObservableObject {
    static let shared = FontPairingManager()
    
    @Published private(set) var savedPairs: [FontPair] = []
    @Published private(set) var recentPairs: [FontPair] = []
    
    private let savedPairsKey = "savedFontPairs"
    private let recentPairsKey = "recentFontPairs"
    private let maxRecentPairs = 10
    
    private init() {
        loadSavedPairs()
        loadRecentPairs()
    }
    
    // MARK: - Public Methods
    
    func savePair(_ pair: FontPair) {
        if !savedPairs.contains(pair) {
            savedPairs.append(pair)
            savePairs()
        }
    }
    
    func removePair(_ pair: FontPair) {
        savedPairs.removeAll { $0 == pair }
        savePairs()
    }
    
    func addRecentPair(_ pair: FontPair) {
        recentPairs.removeAll { $0 == pair }
        recentPairs.insert(pair, at: 0)
        
        if recentPairs.count > maxRecentPairs {
            recentPairs = Array(recentPairs.prefix(maxRecentPairs))
        }
        
        saveRecentPairs()
    }
    
    // MARK: - Private Methods
    
    private func loadSavedPairs() {
        if let data = UserDefaults.standard.data(forKey: savedPairsKey) {
            if let pairs = try? JSONDecoder().decode([FontPair].self, from: data) {
                savedPairs = pairs.filter { $0.isAvailable }
            }
        }
    }
    
    private func savePairs() {
        if let data = try? JSONEncoder().encode(savedPairs) {
            UserDefaults.standard.set(data, forKey: savedPairsKey)
        }
    }
    
    private func loadRecentPairs() {
        if let data = UserDefaults.standard.data(forKey: recentPairsKey) {
            if let pairs = try? JSONDecoder().decode([FontPair].self, from: data) {
                recentPairs = pairs.filter { $0.isAvailable }
            }
        }
    }
    
    private func saveRecentPairs() {
        if let data = try? JSONEncoder().encode(recentPairs) {
            UserDefaults.standard.set(data, forKey: recentPairsKey)
        }
    }
}
