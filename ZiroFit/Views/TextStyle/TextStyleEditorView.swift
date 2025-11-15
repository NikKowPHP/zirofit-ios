import SwiftUI

struct TextStyleEditorView: View {
    @ObservedObject var viewModel: TextStyleEditorViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingSaveAlert = false
    @State private var showingDeleteAlert = false
    @State private var showingFontPicker = false
    @State private var showingColorPicker = false
    @State private var colorPickerBinding: Binding<Color>?
    
    var body: some View {
        NavigationView {
            Form {
                previewSection
                textSection
                fontSection
                colorSection
                spacingSection
                effectsSection
                animationSection
                
                if viewModel.isExistingPreset {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            HStack {
                                Spacer()
                                Text("Delete Preset")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(viewModel.isExistingPreset ? "Edit Style" : "New Style")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellation) {
                    Button("Cancel") {
                        if viewModel.hasChanges {
                            showingSaveAlert = true
                        } else {
                            dismiss()
                        }
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.save()
                        dismiss()
                    }
                    .disabled(!viewModel.isValid)
                }
            }
            .alert("Save Changes?", isPresented: $showingSaveAlert) {
                Button("Discard", role: .destructive) { dismiss() }
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    viewModel.save()
                    dismiss()
                }
            } message: {
                Text("You have unsaved changes. Would you like to save them?")
            }
            .alert("Delete Preset", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    viewModel.delete()
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to delete this preset? This action cannot be undone.")
            }
            .sheet(isPresented: $showingFontPicker) {
                FontPicker(selectedFontName: $viewModel.fontName)
            }
            .sheet(item: $colorPickerBinding) { binding in
                ColorPickerView(color: binding)
            }
        }
    }
    
    // MARK: - Sections
    
    private var previewSection: some View {
        Section(header: Text("Preview")) {
            VStack(alignment: .center, spacing: 16) {
                Text("The quick brown fox jumps over the lazy dog")
                    .font(.custom(viewModel.fontName, size: viewModel.fontSize))
                    .foregroundColor(viewModel.textColor)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(viewModel.backgroundColor.opacity(viewModel.backgroundOpacity))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
                    .scaleEffect(viewModel.scale)
                    .rotationEffect(.degrees(viewModel.rotation))
                    .shadow(
                        color: viewModel.shadowColor.opacity(viewModel.shadowOpacity),
                        radius: viewModel.shadowRadius,
                        x: viewModel.shadowOffset.width,
                        y: viewModel.shadowOffset.height
                    )
                    .padding(.vertical)
                
                // Quick style buttons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        StyleButton(title: "Title", fontName: "Avenir-Black", size: 24) {
                            viewModel.applyQuickStyle(.title)
                        }
                        
                        StyleButton(title: "Subtitle", fontName: "Avenir-Medium", size: 18) {
                            viewModel.applyQuickStyle(.subtitle)
                        }
                        
                        StyleButton(title: "Body", fontName: "Avenir", size: 16) {
                            viewModel.applyQuickStyle(.body)
                        }
                        
                        StyleButton(title: "Caption", fontName: "Avenir-Light", size: 14) {
                            viewModel.applyQuickStyle(.caption)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private var textSection: some View {
        Section(header: Text("Text")) {
            TextField("Style Name", text: $viewModel.name)
                .textInputAutocapitalization(.words)
            
            HStack {
                Text("Font")
                Spacer()
                Button(action: { showingFontPicker = true }) {
                    HStack {
                        Text(viewModel.fontName)
                            .foregroundColor(.primary)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Stepper(value: $viewModel.fontSize, in: 8...72, step: 1) {
                HStack {
                    Text("Size")
                    Spacer()
                    Text("\(Int(viewModel.fontSize)) pt")
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private var colorSection: some View {
        Section(header: Text("Colors")) {
            colorPickerRow("Text Color", color: $viewModel.textColor)
            
            HStack {
                Text("Background")
                Spacer()
                
                ColorPicker("", selection: $viewModel.backgroundColor)
                    .labelsHidden()
                
                Slider(value: $viewModel.backgroundOpacity, in: 0...1, step: 0.1) {
                    Text("Opacity")
                } minimumValueLabel: {
                    Image(systemName: "circle.lefthalf.filled")
                } maximumValueLabel: {
                    Image(systemName: "circle.fill")
                }
                .frame(width: 120)
            }
            
            Toggle("Show Shadow", isOn: $viewModel.hasShadow)
            
            if viewModel.hasShadow {
                colorPickerRow("Shadow Color", color: $viewModel.shadowColor)
                
                VStack(alignment: .leading) {
                    HStack {
                        Text("Shadow Opacity")
                        Spacer()
                        Text("\(Int(viewModel.shadowOpacity * 100))%")
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $viewModel.shadowOpacity, in: 0...1, step: 0.1)
                }
                
                VStack(alignment: .leading) {
                    HStack {
                        Text("Shadow Radius")
                        Spacer()
                        Text("\(Int(viewModel.shadowRadius)) pt")
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $viewModel.shadowRadius, in: 0...20, step: 1)
                }
                
                VStack(alignment: .leading) {
                    Text("Shadow Offset")
                    HStack {
                        Text("X: \(Int(viewModel.shadowOffset.width))")
                        Slider(value: $viewModel.shadowOffset.width, in: -20...20, step: 1)
                    }
                    HStack {
                        Text("Y: \(Int(viewModel.shadowOffset.height))")
                        Slider(value: $viewModel.shadowOffset.height, in: -20...20, step: 1)
                    }
                }
            }
        }
    }
    
    private var spacingSection: some View {
        Section(header: Text("Spacing")) {
            VStack(alignment: .leading) {
                HStack {
                    Text("Letter Spacing")
                    Spacer()
                    Text(String(format: "%.1f", viewModel.letterSpacing))
                        .foregroundColor(.secondary)
                }
                Slider(value: $viewModel.letterSpacing, in: -5...20, step: 0.5)
            }
            
            VStack(alignment: .leading) {
                HStack {
                    Text("Line Spacing")
                    Spacer()
                    Text(String(format: "%.1f", viewModel.lineSpacing))
                        .foregroundColor(.secondary)
                }
                Slider(value: $viewModel.lineSpacing, in: 0...40, step: 1)
            }
            
            Picker("Text Alignment", selection: $viewModel.textAlignment) {
                ForEach(TextAlignment.allCases, id: \.self) { alignment in
                    Text(alignment.displayName).tag(alignment)
                }
            }
        }
    }
    
    private var effectsSection: some View {
        Section(header: Text("Effects")) {
            VStack(alignment: .leading) {
                HStack {
                    Text("Opacity")
                    Spacer()
                    Text("\(Int(viewModel.opacity * 100))%")
                        .foregroundColor(.secondary)
                }
                Slider(value: $viewModel.opacity, in: 0.1...1, step: 0.1)
            }
            
            VStack(alignment: .leading) {
                HStack {
                    Text("Scale")
                    Spacer()
                    Text(String(format: "%.1fx", viewModel.scale))
                        .foregroundColor(.secondary)
                }
                Slider(value: $viewModel.scale, in: 0.5...3, step: 0.1)
            }
            
            VStack(alignment: .leading) {
                HStack {
                    Text("Rotation")
                    Spacer()
                    Text("\(Int(viewModel.rotation))°")
                        .foregroundColor(.secondary)
                }
                Slider(value: $viewModel.rotation, in: -180...180, step: 5)
            }
        }
    }
    
    private var animationSection: some View {
        Section(header: Text("Animation")) {
            Picker("Animation Type", selection: $viewModel.animationType) {
                ForEach(AnimationType.allCases, id: \.self) { type in
                    Text(type.displayName).tag(type)
                }
            }
            
            if viewModel.animationType != .none {
                VStack(alignment: .leading) {
                    HStack {
                        Text("Duration")
                        Spacer()
                        Text(String(format: "%.1fs", viewModel.animationDuration))
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $viewModel.animationDuration, in: 0.1...5, step: 0.1)
                }
                
                VStack(alignment: .leading) {
                    HStack {
                        Text("Delay")
                        Spacer()
                        Text(String(format: "%.1fs", viewModel.animationDelay))
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $viewModel.animationDelay, in: 0...2, step: 0.1)
                }
                
                Picker("Easing", selection: $viewModel.easing) {
                    ForEach(TimingCurve.allCases, id: \.self) { curve in
                        Text(curve.displayName).tag(curve)
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Views
    
    private func colorPickerRow(_ title: String, color: Binding<Color>) -> some View {
        Button {
            colorPickerBinding = color
        } label: {
            HStack {
                Text(title)
                Spacer()
                RoundedRectangle(cornerRadius: 4)
                    .fill(color.wrappedValue)
                    .frame(width: 24, height: 24)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
            }
        }
        .buttonStyle(.plain)
    }
    
    private struct StyleButton: View {
        let title: String
        let fontName: String
        let size: CGFloat
        let action: () -> Void
        
        var body: some View {
            Button(action: action) {
                Text(title)
                    .font(.custom(fontName, size: size))
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Preview

struct TextStyleEditorView_Previews: PreviewProvider {
    static var previews: some View {
        let viewModel = TextStyleEditorViewModel(
            preset: .init(
                name: "Preview Style",
                fontName: "Avenir-Book",
                fontSize: 18,
                textColor: .primary,
                backgroundColor: .clear,
                textAlignment: .center,
                opacity: 1.0,
                scale: 1.0
            ),
            onSave: { _ in },
            onDelete: {}
        )
        
        return NavigationView {
            TextStyleEditorView(viewModel: viewModel)
        }
    }
}
