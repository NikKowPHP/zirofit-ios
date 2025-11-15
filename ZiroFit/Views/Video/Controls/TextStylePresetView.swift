import SwiftUI

struct TextStylePresetView: View {
    @ObservedObject private var presetManager = TextStylePresetManager.shared
    @Binding var textOverlay: TextOverlay
    @State private var showingSaveDialog = false
    @State private var newPresetName = ""
    @State private var showingDeleteAlert = false
    @State private var presetToDelete: TextStylePreset?
    @State private var showingImportExport = false
    @State private var showingPresetOptions = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Style Presets")
                    .font(.headline)
                
                Spacer()
                
                // Add preset button
                Button(action: { showSaveDialog() }) {
                    Image(systemName: "plus.circle.fill")
                        .imageScale(.large)
                }
                
                // More options button
                Menu {
                    Button(action: { showingImportExport = true }) {
                        Label("Import/Export", systemImage: "square.and.arrow.down")
                    }
                    
                    Button(role: .destructive, action: resetToDefaults) {
                        Label("Reset to Defaults", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .imageScale(.large)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            
            // Preset list
            if presetManager.presets.isEmpty {
                emptyStateView
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(presetManager.presets) { preset in
                            presetButton(preset)
                                .contextMenu {
                                    Button(role: .destructive, action: { confirmDelete(preset) }) {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    
                                    Button(action: { duplicatePreset(preset) }) {
                                        Label("Duplicate", systemImage: "plus.square.on.square")
                                    }
                                    
                                    Divider()
                                    
                                    Button(action: { exportPreset(preset) }) {
                                        Label("Export", systemImage: "square.and.arrow.up")
                                    }
                                }
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(height: 120)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
        .alert("Save Preset", isPresented: $showingSaveDialog) {
            TextField("Preset Name", text: $newPresetName)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                saveCurrentStyle()
            }
        }
        .alert("Delete Preset", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let preset = presetToDelete {
                    presetManager.deletePreset(preset)
                }
            }
        } message: {
            Text("Are you sure you want to delete this preset? This action cannot be undone.")
        }
        .sheet(isPresented: $showingImportExport) {
            ImportExportPresetsView()
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "textformat")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            
            Text("No Presets Yet")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Button(action: { showSaveDialog() }) {
                Label("Save Current Style", systemImage: "plus.circle")
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
    
    private func presetButton(_ preset: TextStylePreset) -> some View {
        Button(action: { applyPreset(preset) }) {
            VStack(spacing: 4) {
                // Preview
                ZStack {
                    // Background
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.systemBackground))
                        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
                    
                    // Preview text with style
                    Text("Aa")
                        .font(.custom(preset.fontName, size: 24))
                        .foregroundColor(preset.textColor)
                        .padding(8)
                        .background(preset.backgroundColor)
                        .blendMode(preset.blendMode.blendMode)
                        .opacity(preset.opacity)
                        .overlay(
                            Group {
                                if let outline = preset.outline {
                                    Text("Aa")
                                        .font(.custom(preset.fontName, size: 24))
                                        .foregroundColor(.clear)
                                        .overlay(
                                            Text("Aa")
                                                .font(.custom(preset.fontName, size: 24))
                                                .foregroundColor(.clear)
                                                .modifier(TextOutlineModifier(outline: outline))
                                        )
                                }
                            }
                        )
                        .shadow(
                            color: preset.shadow?.color ?? .clear,
                            radius: preset.shadow?.radius ?? 0,
                            x: preset.shadow?.offset.width ?? 0,
                            y: preset.shadow?.offset.height ?? 0
                        )
                        .scaleEffect(preset.scale)
                        .rotationEffect(.degrees(preset.rotation))
                }
                .frame(width: 60, height: 60)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(presetManager.selectedPreset?.id == preset.id ? Color.accentColor : Color.clear, lineWidth: 2)
                )
                
                // Name
                Text(preset.name)
                    .font(.caption2)
                    .lineLimit(1)
                    .frame(width: 60)
                    .foregroundColor(presetManager.selectedPreset?.id == preset.id ? .accentColor : .primary)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Actions
    
    private func showSaveDialog() {
        newPresetName = "Style \(presetManager.presets.count + 1)"
        showingSaveDialog = true
    }
    
    private func saveCurrentStyle() {
        guard !newPresetName.isEmpty else { return }
        
        let preset = TextStylePreset(
            name: newPresetName,
            fontName: textOverlay.fontName,
            fontSize: textOverlay.fontSize,
            textColor: textOverlay.textColor,
            backgroundColor: textOverlay.backgroundColor,
            shadow: textOverlay.shadow,
            outline: textOverlay.outline,
            letterSpacing: textOverlay.letterSpacing,
            lineSpacing: textOverlay.lineSpacing,
            textAlignment: textOverlay.textAlignment,
            opacity: textOverlay.opacity,
            rotation: textOverlay.rotation,
            scale: textOverlay.scale,
            animationType: textOverlay.animationType,
            animationDuration: textOverlay.animationDuration,
            animationDelay: textOverlay.animationDelay,
            easing: textOverlay.easing,
            blendMode: textOverlay.blendMode,
            isOnPath: textOverlay.isOnPath,
            pathData: textOverlay.pathData,
            isPathClosed: textOverlay.isPathClosed,
            isFlipped: textOverlay.isFlipped,
            isUpsideDown: textOverlay.isUpsideDown,
            pathSpacing: textOverlay.pathSpacing,
            pathTracking: textOverlay.pathTracking
        )
        
        presetManager.savePreset(preset)
    }
    
    private func applyPreset(_ preset: TextStylePreset) {
        presetManager.applyPreset(preset, to: &textOverlay)
        presetManager.selectedPreset = preset
    }
    
    private func confirmDelete(_ preset: TextStylePreset) {
        presetToDelete = preset
        showingDeleteAlert = true
    }
    
    private func duplicatePreset(_ preset: TextStylePreset) {
        var newPreset = preset
        newPreset.id = UUID()
        newPreset.name = "\(preset.name) Copy"
        presetManager.savePreset(newPreset)
    }
    
    private func exportPreset(_ preset: TextStylePreset) {
        // Implementation for exporting preset
        // This would typically use UIActivityViewController or similar
        print("Exporting preset: \(preset.name)")
    }
    
    private func resetToDefaults() {
        let defaultPresets = TextStylePresetManager.defaultPresets()
        presetManager.presets = defaultPresets
        presetManager.savePresets()
    }
}

// MARK: - Preview

struct TextStylePresetView_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            TextStylePresetView(textOverlay: .constant(TextOverlay.default()))
                .padding()
                .previewLayout(.sizeThatFits)
            
            Spacer()
        }
        .background(Color(.systemGroupedBackground))
    }
}
