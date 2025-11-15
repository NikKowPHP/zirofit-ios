import SwiftUI
import Combine
import WatermelonDB

class TextStylePresetManager: ObservableObject {
    static let shared = TextStylePresetManager()
    
    @Published private(set) var presets: [TextStylePreset] = []
    @Published var selectedPreset: TextStylePreset?
    
    private let presetsKey = "savedTextStylePresets"
    private let selectedPresetKey = "selectedTextStylePreset"
    private let database = Database.shared
    private var cancellables = Set<AnyCancellable>()
    private var isSyncing = false
    
    private init() {
        loadPresets()
        setupBindings()
    }
    
    // MARK: - Public Methods
    
    func savePreset(_ preset: TextStylePreset) {
        if let index = presets.firstIndex(where: { $0.id == preset.id }) {
            // Update existing preset
            presets[index] = preset
        } else {
            // Add new preset
            presets.append(preset)
        }
        
        // Auto-select the saved/updated preset
        selectedPreset = preset
        
        // Save to UserDefaults
        savePresets()
    }
    
    func deletePreset(_ preset: TextStylePreset) {
        presets.removeAll { $0.id == preset.id }
        
        // Deselect if the deleted preset was selected
        if selectedPreset?.id == preset.id {
            selectedPreset = nil
        }
        
        // Save to UserDefaults
        savePresets()
    }
    
    func applyPreset(_ preset: TextStylePreset, to textOverlay: inout TextOverlay) {
        textOverlay.fontName = preset.fontName
        textOverlay.fontSize = preset.fontSize
        textOverlay.textColor = preset.textColor
        textOverlay.backgroundColor = preset.backgroundColor
        textOverlay.shadow = preset.shadow
        textOverlay.outline = preset.outline
        textOverlay.letterSpacing = preset.letterSpacing
        textOverlay.lineSpacing = preset.lineSpacing
        textOverlay.textAlignment = preset.textAlignment
        textOverlay.opacity = preset.opacity
        textOverlay.rotation = preset.rotation
        textOverlay.scale = preset.scale
        
        // Animation
        textOverlay.animationType = preset.animationType
        textOverlay.animationDuration = preset.animationDuration
        textOverlay.animationDelay = preset.animationDelay
        textOverlay.easing = preset.easing
        
        // Blend mode
        textOverlay.blendMode = preset.blendMode
        
        // Path
        textOverlay.isOnPath = preset.isOnPath
        textOverlay.pathData = preset.pathData
        textOverlay.isPathClosed = preset.isPathClosed
        textOverlay.isFlipped = preset.isFlipped
        textOverlay.isUpsideDown = preset.isUpsideDown
        textOverlay.pathSpacing = preset.pathSpacing
        textOverlay.pathTracking = preset.pathTracking
    }
    
    // MARK: - Private Methods
    
    private func setupBindings() {
        // Auto-save when presets change
        $presets
            .dropFirst() // Skip initial value
            .debounce(for: 0.5, scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.savePresets()
                self?.syncWithServer()
            }
            .store(in: &cancellables)
        
        // Listen for sync service updates
        NotificationCenter.default.publisher(for: .syncDidComplete)
            .sink { [weak self] _ in
                self?.fetchFromServer()
            }
            .store(in: &cancellables)
            
        // Initial sync
        fetchFromServer()
    }
    
    private func savePresets() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(presets)
            UserDefaults.standard.set(data, forKey: presetsKey)
            
            if let selectedId = selectedPreset?.id.uuidString {
                UserDefaults.standard.set(selectedId, forKey: selectedPresetKey)
            }
            
            // Update modification date for sync
            UserDefaults.standard.set(Date(), forKey: "lastLocalModificationDate")
        } catch {
            print("Failed to save presets: \(error)")
        }
    }
    
    private func loadPresets() {
        // First try to load from UserDefaults
        if let data = UserDefaults.standard.data(forKey: presetsKey) {
            do {
                let decoder = JSONDecoder()
                let loadedPresets = try decoder.decode([TextStylePreset].self, from: data)
                presets = loadedPresets
                
                // Restore selected preset
                if let selectedId = UserDefaults.standard.string(forKey: selectedPresetKey),
                   let preset = presets.first(where: { $0.id.uuidString == selectedId }) {
                    selectedPreset = preset
                }
                return
            } catch {
                print("Failed to load presets from UserDefaults: \(error)")
            }
        }
        
        // If no local presets, check iCloud
        syncWithCloud()
    }
    
    // MARK: - Server Sync
    
    private func syncWithServer() {
        Task {
            do {
                isSyncing = true
                
                // Convert presets to WatermelonDB models
                let presetModels = presets.map { preset -> TextStylePresetModel in
                    let model = TextStylePresetModel()
                    model.id = preset.id.uuidString
                    model.name = preset.name
                    // Map other properties...
                    return model
                }
                
                // Save to local database
                try await database.write { db in
                    try presetModels.forEach { try db.insert($0) }
                }
                
                // Trigger sync service
                await SyncService.shared.sync()
                
                isSyncing = false
            } catch {
                print("Error syncing presets: \(error)")
                isSyncing = false
            }
        }
    }
    
    private func fetchFromServer() {
        Task {
            do {
                isSyncing = true
                
                // Fetch from local database (which will be synced by WatermelonDB)
                let presetModels: [TextStylePresetModel] = try await database.getAll()
                
                // Convert to TextStylePreset
                let serverPresets = presetModels.compactMap { model -> TextStylePreset? in
                    // Convert model to preset
                    // This is a simplified example - you'll need to map all properties
                    return TextStylePreset(
                        id: UUID(uuidString: model.id) ?? UUID(),
                        name: model.name,
                        // Map other properties...
                    )
                }
                
                // Update local presets
                DispatchQueue.main.async { [weak self] in
                    self?.presets = serverPresets
                    self?.isSyncing = false
                }
            } catch {
                print("Error fetching presets: \(error)")
                isSyncing = false
            }
        }
    }
    
    // MARK: - Default Presets
    
    static func defaultPresets() -> [TextStylePreset] {
        return [
            TextStylePreset(
                name: "Title",
                fontName: "Avenir-Black",
                fontSize: 48,
                textColor: .white,
                backgroundColor: .clear,
                shadow: TextShadow(color: .black.opacity(0.7), radius: 3, offset: CGSize(width: 1, height: 1)),
                outline: nil,
                letterSpacing: 1,
                lineSpacing: 1.2,
                textAlignment: .center,
                opacity: 1.0,
                rotation: 0,
                scale: 1.0,
                animationType: .fadeIn,
                animationDuration: 1.0,
                animationDelay: 0,
                easing: .easeInOut,
                blendMode: .normal,
                isOnPath: false,
                pathData: nil,
                isPathClosed: false,
                isFlipped: false,
                isUpsideDown: false,
                pathSpacing: 0,
                pathTracking: 0
            ),
            TextStylePreset(
                name: "Subtitle",
                fontName: "Avenir-Medium",
                fontSize: 32,
                textColor: .white,
                backgroundColor: .clear,
                shadow: TextShadow(color: .black.opacity(0.5), radius: 2, offset: CGSize(width: 1, height: 1)),
                outline: nil,
                letterSpacing: 0.5,
                lineSpacing: 1.1,
                textAlignment: .center,
                opacity: 0.9,
                rotation: 0,
                scale: 1.0,
                animationType: .slide,
                animationDuration: 0.8,
                animationDelay: 0.3,
                easing: .easeOut,
                blendMode: .overlay,
                isOnPath: false,
                pathData: nil,
                isPathClosed: false,
                isFlipped: false,
                isUpsideDown: false,
                pathSpacing: 0,
                pathTracking: 0
            ),
            TextStylePreset(
                name: "Call to Action",
                fontName: "Avenir-Black",
                fontSize: 36,
                textColor: .white,
                backgroundColor: .blue,
                shadow: TextShadow(color: .black.opacity(0.3), radius: 2, offset: CGSize(width: 1, height: 1)),
                outline: TextOutline(color: .white, width: 2),
                letterSpacing: 1,
                lineSpacing: 1.0,
                textAlignment: .center,
                opacity: 1.0,
                rotation: 0,
                scale: 1.0,
                animationType: .bounce,
                animationDuration: 1.2,
                animationDelay: 0,
                easing: .spring,
                blendMode: .normal,
                isOnPath: false,
                pathData: nil,
                isPathClosed: false,
                isFlipped: false,
                isUpsideDown: false,
                pathSpacing: 0,
                pathTracking: 0
            )
        ]
    }
}
