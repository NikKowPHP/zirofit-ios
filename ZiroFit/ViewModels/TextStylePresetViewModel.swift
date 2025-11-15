import SwiftUI
import Combine

@MainActor
final class TextStylePresetViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published private(set) var presets: [TextStylePreset] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?
    @Published var selectedPresetId: String?
    
    // Search and filtering
    @Published var searchText = ""
    @Published var selectedCategory: String? = nil
    
    // New preset state
    @Published var isShowingNewPreset = false
    @Published var newPresetName = ""
    
    // Alert state
    @Published var alertItem: AlertItem?
    
    // MARK: - Private Properties
    
    private let repository: TextStylePresetRepositoryProtocol
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var categories: [String] {
        Array(Set(presets.map { $0.category })).sorted()
    }
    
    var filteredPresets: [TextStylePreset] {
        var result = presets
        
        // Apply category filter
        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            let searchLower = searchText.lowercased()
            result = result.filter {
                $0.name.lowercased().contains(searchLower) ||
                $0.fontName.lowercased().contains(searchLower)
            }
        }
        
        return result
    }
    
    var selectedPreset: TextStylePreset? {
        guard let id = selectedPresetId else { return nil }
        return presets.first { $0.id == id }
    }
    
    // MARK: - Initialization
    
    init(repository: TextStylePresetRepositoryProtocol = TextStylePresetRepository()) {
        self.repository = repository
        setupBindings()
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Observe changes from repository
        repository.observeChanges()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.error = error
                        self?.alertItem = AlertItem(
                            title: "Error",
                            message: error.localizedDescription,
                            dismissButton: .default(Text("OK"))
                        )
                    }
                },
                receiveValue: { [weak self] presets in
                    self?.presets = presets
                }
            )
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    func loadPresets() async {
        isLoading = true
        error = nil
        
        do {
            presets = try await repository.fetchAll()
        } catch {
            self.error = error
            alertItem = AlertItem(
                title: "Error Loading Presets",
                message: error.localizedDescription,
                dismissButton: .default(Text("OK"))
            )
        }
        
        isLoading = false
    }
    
    func selectPreset(_ preset: TextStylePreset) {
        selectedPresetId = preset.id
    }
    
    func createNewPreset() {
        newPresetName = ""
        isShowingNewPreset = true
    }
    
    func saveNewPreset() async {
        guard !newPresetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            alertItem = AlertItem(
                title: "Invalid Name",
                message: "Please enter a name for the preset.",
                dismissButton: .default(Text("OK"))
            )
            return
        }
        
        var newPreset = TextStylePreset(
            name: newPresetName.trimmingCharacters(in: .whitespacesAndNewlines),
            fontName: "Avenir",
            fontSize: 24,
            textColor: .white,
            backgroundColor: .clear,
            textAlignment: .center,
            opacity: 1.0,
            scale: 1.0
        )
        
        do {
            try await repository.save(&newPreset)
            isShowingNewPreset = false
            selectedPresetId = newPreset.id
        } catch {
            alertItem = AlertItem(
                title: "Error Saving Preset",
                message: error.localizedDescription,
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    func updatePreset(_ preset: TextStylePreset) async {
        var updatedPreset = preset
        do {
            try await repository.save(&updatedPreset)
        } catch {
            alertItem = AlertItem(
                title: "Error Updating Preset",
                message: error.localizedDescription,
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    func deletePreset(_ preset: TextStylePreset) async {
        do {
            try await repository.delete(id: preset.id)
            if selectedPresetId == preset.id {
                selectedPresetId = nil
            }
        } catch {
            alertItem = AlertItem(
                title: "Error Deleting Preset",
                message: error.localizedDescription,
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    func duplicatePreset(_ preset: TextStylePreset) async {
        var newPreset = preset
        newPreset.name = "\(preset.name) (Copy)"
        newPreset.id = UUID().uuidString
        
        do {
            try await repository.save(&newPreset)
            selectedPresetId = newPreset.id
        } catch {
            alertItem = AlertItem(
                title: "Error Duplicating Preset",
                message: error.localizedDescription,
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    // MARK: - Preview Support
    
    #if DEBUG
    static var preview: TextStylePresetViewModel {
        let viewModel = TextStylePresetViewModel(repository: MockTextStylePresetRepository())
        viewModel.presets = [
            .init(
                name: "Title Style",
                fontName: "Avenir-Black",
                fontSize: 32,
                textColor: .white,
                backgroundColor: .clear,
                textAlignment: .center,
                opacity: 1.0,
                scale: 1.0
            ),
            .init(
                name: "Subtitle",
                fontName: "Avenir-Medium",
                fontSize: 24,
                textColor: .gray,
                backgroundColor: .clear,
                textAlignment: .center,
                opacity: 0.9,
                scale: 1.0
            )
        ]
        return viewModel
    }
    #endif
}

// MARK: - Alert Support

struct AlertItem: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let dismissButton: Alert.Button
}
