import SwiftUI
import UniformTypeIdentifiers

struct ImportExportPresetsView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject private var presetManager = TextStylePresetManager.shared
    
    @State private var showingImportPicker = false
    @State private var showingExportPicker = false
    @State private var showingImportSuccess = false
    @State private var showingImportError = false
    @State private var importError: Error?
    @State private var exportURL: URL?
    
    var body: some View {
        NavigationView {
            List {
                // Export Section
                Section(header: Text("Export")) {
                    Button(action: { exportAllPresets() }) {
                        Label("Export All Presets", systemImage: "square.and.arrow.up")
                    }
                    
                    if !presetManager.presets.isEmpty {
                        NavigationLink(destination: SelectPresetsToExportView()) {
                            Label("Select Presets to Export", systemImage: "checkmark.circle")
                        }
                    }
                }
                
                // Import Section
                Section(header: Text("Import")) {
                    Button(action: { showingImportPicker = true }) {
                        Label("Import Presets", systemImage: "square.and.arrow.down")
                    }
                    
                    if !presetManager.presets.isEmpty {
                        Button(role: .destructive, action: confirmDeleteAll) {
                            Label("Delete All Presets", systemImage: "trash")
                        }
                    }
                }
                
                // Defaults Section
                Section(header: Text("Defaults")) {
                    Button(action: restoreDefaultPresets) {
                        Label("Restore Default Presets", systemImage: "arrow.counterclockwise")
                    }
                }
                
                // Info Section
                if !presetManager.presets.isEmpty {
                    Section(footer: Text("Tap and hold on a preset to duplicate or delete it.")) {
                        EmptyView()
                    }
                }
            }
            .navigationTitle("Import/Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $showingImportPicker,
                allowedContentTypes: [UTType.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result: result)
            }
            .fileExporter(
                isPresented: $showingExportPicker,
                document: PresetsDocument(presets: presetManager.presets),
                contentType: .json,
                defaultFilename: "Text Style Presets"
            ) { result in
                handleExport(result: result)
            }
            .alert("Import Successful", isPresented: $showingImportSuccess) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your presets have been imported successfully.")
            }
            .alert("Import Error", isPresented: $showingImportError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importError?.localizedDescription ?? "An unknown error occurred while importing presets.")
            }
        }
    }
    
    // MARK: - Import/Export Methods
    
    private func exportAllPresets() {
        showingExportPicker = true
    }
    
    private func handleImport(result: Result<[URL], Error>) {
        do {
            let selectedFile = try result.get().first
            guard let fileURL = selectedFile else { return }
            
            // Check file size (limit to 10MB)
            let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
            let fileSize = attributes[.size] as? Int64 ?? 0
            guard fileSize < 10_000_000 else {
                throw NSError(domain: "com.zirofit.import", code: 0, userInfo: [
                    NSLocalizedDescriptionKey: "File is too large. Maximum size is 10MB."
                ])
            }
            
            // Read file
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            let importedPresets = try decoder.decode([TextStylePreset].self, from: data)
            
            // Merge with existing presets (avoiding duplicates by ID)
            var updatedPresets = presetManager.presets
            for preset in importedPresets {
                if !updatedPresets.contains(where: { $0.id == preset.id }) {
                    updatedPresets.append(preset)
                }
            }
            
            // Update and save
            presetManager.presets = updatedPresets
            presetManager.savePresets()
            
            showingImportSuccess = true
        } catch {
            importError = error
            showingImportError = true
        }
    }
    
    private func handleExport(result: Result<URL, Error>) {
        // Handle export result if needed
    }
    
    // MARK: - Preset Management
    
    private func confirmDeleteAll() {
        let alert = UIAlertController(
            title: "Delete All Presets",
            message: "Are you sure you want to delete all custom presets? This action cannot be undone.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete All", style: .destructive) { _ in
            deleteAllPresets()
        })
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            rootViewController.present(alert, animated: true)
        }
    }
    
    private func deleteAllPresets() {
        presetManager.presets = []
        presetManager.savePresets()
    }
    
    private func restoreDefaultPresets() {
        let defaultPresets = TextStylePresetManager.defaultPresets()
        presetManager.presets = defaultPresets
        presetManager.savePresets()
    }
}

// MARK: - Document Type for Export

struct PresetsDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    
    var presets: [TextStylePreset]
    
    init(presets: [TextStylePreset]) {
        self.presets = presets
    }
    
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let decoder = JSONDecoder()
        presets = try decoder.decode([TextStylePreset].self, from: data)
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(presets)
        return FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Select Presets to Export View

struct SelectPresetsToExportView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject private var presetManager = TextStylePresetManager.shared
    
    @State private var selectedPresets = Set<UUID>()
    @State private var showingExportPicker = false
    
    var body: some View {
        List(presetManager.presets, id: \.id, selection: $selectedPresets) { preset in
            HStack {
                // Preview
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemBackground))
                        .frame(width: 40, height: 40)
                        .shadow(color: Color.black.opacity(0.1), radius: 1, x: 0, y: 1)
                    
                    Text("Aa")
                        .font(.custom(preset.fontName, size: 18))
                        .foregroundColor(preset.textColor)
                        .padding(4)
                        .background(preset.backgroundColor)
                        .blendMode(preset.blendMode.blendMode)
                        .opacity(preset.opacity)
                        .scaleEffect(preset.scale * 0.8)
                }
                
                Text(preset.name)
                    .font(.subheadline)
                
                Spacer()
                
                if selectedPresets.contains(preset.id) {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                toggleSelection(for: preset.id)
            }
        }
        .environment(\.editMode, .constant(EditMode.active))
        .navigationTitle("Select Presets")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Export") {
                    exportSelectedPresets()
                }
                .disabled(selectedPresets.isEmpty)
            }
            
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .fileExporter(
            isPresented: $showingExportPicker,
            document: PresetsDocument(presets: selectedPresetsArray()),
            contentType: .json,
            defaultFilename: "Selected Text Style Presets"
        ) { _ in
            // Handle export completion
        }
    }
    
    private func toggleSelection(for id: UUID) {
        if selectedPresets.contains(id) {
            selectedPresets.remove(id)
        } else {
            selectedPresets.insert(id)
        }
    }
    
    private func selectedPresetsArray() -> [TextStylePreset] {
        return presetManager.presets.filter { selectedPresets.contains($0.id) }
    }
    
    private func exportSelectedPresets() {
        showingExportPicker = true
    }
}

// MARK: - Preview

struct ImportExportPresetsView_Previews: PreviewProvider {
    static var previews: some View {
        ImportExportPresetsView()
    }
}
