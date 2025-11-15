import SwiftUI

struct TextOverlayView: View {
    @Binding var overlays: [TextOverlay]
    @State private var newOverlay = ""
    @State private var selectedOverlay: TextOverlay?
    @State private var showFontPicker = false
    @State private var showColorPicker = false
    @State private var showAnimationOptions = false
    @State private var isDragging = false
    @State private var dragOffset: CGSize = .zero
    
    // Text properties
    @State private var fontSize: CGFloat = 24
    @State private var textColor: Color = .white
    @State private var fontName: String = "Avenir"
    @State private var backgroundColor: Color = .clear
    
    // Animation properties
    @State private var animationType: AnimationType = .none
    @State private var animationDuration: Double = 2.0
    @State private var animationStartTime: Double = 0.0
    @State private var animationEndTime: Double = 10.0
    @State private var isVisible: Bool = true
    @State private var easing: EasingType = .easeInOut
    
    // Advanced text styling
    @State private var textAlignment: TextAlignment = .center
    @State private var hasShadow: Bool = false
    @State private var shadowColor: Color = .black
    @State private var shadowRadius: CGFloat = 3.0
    @State private var shadowOffset: CGSize = CGSize(width: 1, height: 1)
    @State private var hasOutline: Bool = false
    @State private var outlineColor: Color = .black
    @State private var outlineWidth: CGFloat = 1.0
    @State private var lineSpacing: CGFloat = 1.0
    @State private var letterSpacing: CGFloat = 0.0
    @State private var opacity: Double = 1.0
    @State private var rotation: Double = 0.0
    @State private var scale: CGFloat = 1.0
    
    private let availableFonts = ["Avenir", "Helvetica", "Times New Roman", "Courier", "Georgia"]
    private let animationTypes: [AnimationType] = [.none, .fade, .slide, .typewriter]
    
    var body: some View {
        VStack(spacing: 16) {
            // Preview area
            ZStack {
                Color.black.opacity(0.1)
                    .frame(height: 150)
                    .cornerRadius(12)
                
                if let selected = selectedOverlay {
                    Text(selected.text)
                        .font(.custom(selected.fontName, size: selected.fontSize))
                        .foregroundColor(selected.textColor)
                        .multilineTextAlignment(selected.textAlignment)
                        .lineSpacing(selected.lineSpacing)
                        .tracking(selected.letterSpacing)
                        .opacity(selected.opacity)
                        .rotationEffect(.degrees(selected.rotation))
                        .scaleEffect(selected.scale)
                        .shadow(
                            color: selected.hasShadow ? selected.shadowColor : .clear,
                            radius: selected.shadowRadius,
                            x: selected.shadowOffset.width,
                            y: selected.shadowOffset.height
                        )
                        .overlay(
                            selected.hasOutline ?
                            Text(selected.text)
                                .font(.custom(selected.fontName, size: selected.fontSize))
                                .foregroundColor(selected.outlineColor)
                                .blur(radius: selected.outlineWidth)
                                .opacity(selected.opacity)
                            : nil
                        )
                        .padding(8)
                        .background(selected.backgroundColor)
                        .cornerRadius(8)
                        .offset(selected.position)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    if !isDragging {
                                        isDragging = true
                                    }
                                    dragOffset = value.translation
                                }
                                .onEnded { value in
                                    updateSelectedOverlayPosition(value.translation)
                                    dragOffset = .zero
                                    isDragging = false
                                }
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.blue, lineWidth: 2)
                                .opacity(selectedOverlay == selected ? 1 : 0)
                        )
                } else {
                    Text("Tap + to add text")
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            
            // Text input
            HStack {
                TextField("Enter text", text: $newOverlay)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button(action: addNewOverlay) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .disabled(newOverlay.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal)
            
            // Text styling controls
            if selectedOverlay != nil {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        // Font size
                        VStack {
                            Text("Size")
                                .font(.caption)
                            Stepper("\(Int(fontSize))", value: $fontSize, in: 12...72, step: 2)
                                .onChange(of: fontSize) { _ in updateSelectedOverlay() }
                                .frame(width: 100)
                        }
                        
                        // Font picker
                        Button(action: { showFontPicker = true }) {
                            VStack {
                                Text("Font")
                                    .font(.caption)
                                Text(fontName)
                                    .font(.caption)
                                    .padding(4)
                                    .background(Color.blue.opacity(0.2))
                                    .cornerRadius(4)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        // Text color
                        ColorPicker("Text", selection: $textColor)
                            .onChange(of: textColor) { _ in updateSelectedOverlay() }
                            .frame(width: 50)
                        
                        // Background color
                        ColorPicker("Background", selection: $backgroundColor)
                            .onChange(of: backgroundColor) { _ in updateSelectedOverlay() }
                            .frame(width: 50)
                        
                        // Animation
                        Button(action: { showAnimationOptions = true }) {
                            VStack {
                                Text("Animation")
                                    .font(.caption)
                                Text(animationType.rawValue.capitalized)
                                    .font(.caption)
                                    .padding(4)
                                    .background(Color.blue.opacity(0.2))
                                    .cornerRadius(4)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        // Delete button
                        Button(action: deleteSelectedOverlay) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(height: 80)
            }
            
            // Text styling controls
            if selectedOverlay != nil {
                textStylingControls
            }
            
            // Overlay list
            if !overlays.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Text Overlays")
                        .font(.subheadline.bold())
                        .padding(.horizontal)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(overlays) { overlay in
                                Text(overlay.text)
                                    .font(.caption)
                                    .lineLimit(1)
                                    .padding(8)
                                    .background(selectedOverlay?.id == overlay.id ? Color.blue.opacity(0.2) : Color.gray.opacity(0.2))
                                    .cornerRadius(8)
                                    .onTapGesture {
                                        selectOverlay(overlay)
                                    }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .frame(height: 50)
                }
            }
        }
        .padding(.vertical, 8)
        .sheet(isPresented: $showFontPicker) {
            FontPicker(selectedFont: $fontName, availableFonts: availableFonts)
        }
        .confirmationDialog("Select Animation", isPresented: $showAnimationOptions, titleVisibility: .visible) {
            ForEach(animationTypes, id: \.self) { type in
                Button(type.rawValue.capitalized) {
                    animationType = type
                    updateSelectedOverlay()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .onChange(of: selectedOverlay) { overlay in
            if let overlay = overlay {
                fontSize = overlay.fontSize
                textColor = overlay.textColor
                fontName = overlay.fontName
                backgroundColor = overlay.backgroundColor
                animationType = overlay.animationType
                animationDuration = overlay.animationDuration
            }
        }
    }
    
    private var textStylingControls: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Animation Controls
                GroupBox(label: Text("Animation")) {
                    TextAnimationControls(
                        animationType: $animationType,
                        animationDuration: $animationDuration,
                        startTime: $animationStartTime,
                        endTime: $animationEndTime,
                        isVisible: $isVisible,
                        totalDuration: 10.0 // This should come from your video duration
                    )
                    .onChange(of: animationType) { _ in updateSelectedOverlay() }
                    .onChange(of: animationDuration) { _ in updateSelectedOverlay() }
                    .onChange(of: easing) { _ in updateSelectedOverlay() }
                }
                
                // Basic Styling
                GroupBox(label: Text("Basic")) {
                    VStack(alignment: .leading, spacing: 8) {
                        // Font size
                        VStack {
                            Text("Size")
                                .font(.caption)
                            Stepper("\(Int(fontSize))", value: $fontSize, in: 12...72, step: 2)
                                .onChange(of: fontSize) { _ in updateSelectedOverlay() }
                                .frame(width: 100)
                        }
                        
                        // Text color
                        ColorPicker("Text", selection: $textColor)
                            .onChange(of: textColor) { _ in updateSelectedOverlay() }
                            .frame(width: 50)
                        
                        // Background color
                        ColorPicker("Background", selection: $backgroundColor)
                            .onChange(of: backgroundColor) { _ in updateSelectedOverlay() }
                            .frame(width: 50)
                    }
                }
                
                // Advanced Styling
                GroupBox(label: Text("Advanced")) {
                    VStack(alignment: .leading, spacing: 8) {
                        // Text alignment
                        Picker("Text Alignment", selection: $textAlignment) {
                            ForEach(TextAlignment.allCases, id: \.self) {
                                Text($0.rawValue.capitalized).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: textAlignment) { _ in updateSelectedOverlay() }
                        
                        // Shadow
                        Toggle("Shadow", isOn: $hasShadow)
                            .onChange(of: hasShadow) { _ in updateSelectedOverlay() }
                        if hasShadow {
                            ColorPicker("Shadow Color", selection: $shadowColor)
                                .onChange(of: shadowColor) { _ in updateSelectedOverlay() }
                                .frame(width: 50)
                            Stepper("Shadow Radius", value: $shadowRadius, in: 0...10, step: 1)
                                .onChange(of: shadowRadius) { _ in updateSelectedOverlay() }
                                .frame(width: 100)
                            Stepper("Shadow Offset X", value: $shadowOffset.width, in: -10...10, step: 1)
                                .onChange(of: shadowOffset.width) { _ in updateSelectedOverlay() }
                                .frame(width: 100)
                            Stepper("Shadow Offset Y", value: $shadowOffset.height, in: -10...10, step: 1)
                                .onChange(of: shadowOffset.height) { _ in updateSelectedOverlay() }
                                .frame(width: 100)
                        }
                        
                        // Outline
                        Toggle("Outline", isOn: $hasOutline)
                            .onChange(of: hasOutline) { _ in updateSelectedOverlay() }
                        if hasOutline {
                            ColorPicker("Outline Color", selection: $outlineColor)
                                .onChange(of: outlineColor) { _ in updateSelectedOverlay() }
                                .frame(width: 50)
                            Stepper("Outline Width", value: $outlineWidth, in: 0...10, step: 1)
                                .onChange(of: outlineWidth) { _ in updateSelectedOverlay() }
                                .frame(width: 100)
                        }
                        
                        // Line spacing
                        Stepper("Line Spacing", value: $lineSpacing, in: 0...10, step: 1)
                            .onChange(of: lineSpacing) { _ in updateSelectedOverlay() }
                            .frame(width: 100)
                        
                        // Letter spacing
                        Stepper("Letter Spacing", value: $letterSpacing, in: -10...10, step: 1)
                            .onChange(of: letterSpacing) { _ in updateSelectedOverlay() }
                            .frame(width: 100)
                        
                        // Opacity
                        Slider("Opacity", value: $opacity)
                            .onChange(of: opacity) { _ in updateSelectedOverlay() }
                        
                        // Rotation
                        Stepper("Rotation", value: $rotation, in: -360...360, step: 1)
                            .onChange(of: rotation) { _ in updateSelectedOverlay() }
                            .frame(width: 100)
                        
                        // Scale
                        Stepper("Scale", value: $scale, in: 0.1...10, step: 0.1)
                            .onChange(of: scale) { _ in updateSelectedOverlay() }
                            .frame(width: 100)
                    }
                }
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func addNewOverlay() {
        let newOverlay = TextOverlay(
            text: newOverlay,
            fontSize: fontSize,
            textColor: textColor,
            fontName: fontName,
            backgroundColor: backgroundColor,
            position: .zero,
            animationType: animationType,
            animationDuration: animationDuration
        )
        
        overlays.append(newOverlay)
        selectedOverlay = newOverlay
        self.newOverlay = ""
    }
    
    private func selectOverlay(_ overlay: TextOverlay) {
        selectedOverlay = overlay
        
        // Update all the state variables to match the selected overlay
        fontSize = overlay.fontSize
        textColor = overlay.textColor
        fontName = overlay.fontName
        backgroundColor = overlay.backgroundColor
        animationType = overlay.animationType
        animationDuration = overlay.animationDuration
        animationStartTime = overlay.animationStartTime
        animationEndTime = overlay.animationEndTime
        isVisible = overlay.isVisible
        easing = overlay.easing
        textAlignment = overlay.textAlignment
        hasShadow = overlay.hasShadow
        shadowColor = overlay.shadowColor
        shadowRadius = overlay.shadowRadius
        shadowOffset = overlay.shadowOffset
        hasOutline = overlay.hasOutline
        outlineColor = overlay.outlineColor
        outlineWidth = overlay.outlineWidth
        lineSpacing = overlay.lineSpacing
        letterSpacing = overlay.letterSpacing
        opacity = overlay.opacity
        rotation = overlay.rotation
        scale = overlay.scale
    }
    
    private func updateSelectedOverlay() {
        guard let index = overlays.firstIndex(where: { $0.id == selectedOverlay?.id }) else { return }
        
        var updatedOverlay = overlays[index]
        updatedOverlay.fontSize = fontSize
        updatedOverlay.textColor = textColor
        updatedOverlay.fontName = fontName
        updatedOverlay.backgroundColor = backgroundColor
        updatedOverlay.animationType = animationType
        updatedOverlay.animationDuration = animationDuration
        updatedOverlay.animationStartTime = animationStartTime
        updatedOverlay.animationEndTime = animationEndTime
        updatedOverlay.isVisible = isVisible
        updatedOverlay.easing = easing
        updatedOverlay.textAlignment = textAlignment
        updatedOverlay.hasShadow = hasShadow
        updatedOverlay.shadowColor = shadowColor
        updatedOverlay.shadowRadius = shadowRadius
        updatedOverlay.shadowOffset = shadowOffset
        updatedOverlay.hasOutline = hasOutline
        updatedOverlay.outlineColor = outlineColor
        updatedOverlay.outlineWidth = outlineWidth
        updatedOverlay.lineSpacing = lineSpacing
        updatedOverlay.letterSpacing = letterSpacing
        updatedOverlay.opacity = opacity
        updatedOverlay.rotation = rotation
        updatedOverlay.scale = scale
        
        overlays[index] = updatedOverlay
        selectedOverlay = updatedOverlay
    }
    
    private func updateSelectedOverlayPosition(_ translation: CGSize) {
        guard let index = overlays.firstIndex(where: { $0.id == selectedOverlay?.id }) else { return }
        
        var updatedOverlay = overlays[index]
        updatedOverlay.position = CGSize(
            width: updatedOverlay.position.width + translation.width,
            height: updatedOverlay.position.height + translation.height
        )
        
        overlays[index] = updatedOverlay
        selectedOverlay = updatedOverlay
    }
    
    private func deleteSelectedOverlay() {
        guard let selected = selectedOverlay,
              let index = overlays.firstIndex(where: { $0.id == selected.id }) else { return }
        
        overlays.remove(at: index)
        selectedOverlay = overlays.first
    }
}

// MARK: - Models

struct TextOverlay: Identifiable, Equatable {
    let id = UUID()
    var text: String
    var fontSize: CGFloat
    var textColor: Color
    var fontName: String
    var backgroundColor: Color
    var position: CGSize
    
    // Animation properties
    var animationType: AnimationType = .none
    var animationDuration: Double = 2.0
    var animationStartTime: Double = 0.0
    var animationEndTime: Double = 10.0
    var isVisible: Bool = true
    var easing: EasingType = .easeInOut
    
    // Text styling
    var textAlignment: TextAlignment = .center
    var hasShadow: Bool = false
    var shadowColor: Color = .black
    var shadowRadius: CGFloat = 3.0
    var shadowOffset: CGSize = CGSize(width: 1, height: 1)
    var hasOutline: Bool = false
    var outlineColor: Color = .black
    var outlineWidth: CGFloat = 1.0
    var lineSpacing: CGFloat = 1.0
    var letterSpacing: CGFloat = 0.0
    var opacity: Double = 1.0
    var rotation: Double = 0.0
    var scale: CGFloat = 1.0
    
    static func == (lhs: TextOverlay, rhs: TextOverlay) -> Bool {
        lhs.id == rhs.id
    }
    
    // Helper for creating a default overlay
    static func `default`(text: String = "New Text") -> TextOverlay {
        TextOverlay(
            text: text,
            fontSize: 24,
            textColor: .white,
            fontName: "Avenir",
            backgroundColor: .clear,
            position: .zero
        )
    }
}

enum AnimationType: String, CaseIterable {
    case none = "none"
    case fade = "fade"
    case slide = "slide"
    case typewriter = "typewriter"
}

// MARK: - Font Picker

struct FontPicker: View {
    @Binding var selectedFont: String
    let availableFonts: [String]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            List(availableFonts, id: \.self) { font in
                Button(action: {
                    selectedFont = font
                    dismiss()
                }) {
                    HStack {
                        Text(font)
                            .font(.custom(font, size: 18))
                        Spacer()
                        if selectedFont == font {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .navigationTitle("Select Font")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct TextOverlayView_Previews: PreviewProvider {
    static var previews: some View {
        TextOverlayView(
            overlays: .constant([
                TextOverlay(
                    text: "Sample Text",
                    fontSize: 24,
                    textColor: .white,
                    fontName: "Avenir",
                    backgroundColor: .blue.opacity(0.7),
                    position: .zero,
                    animationType: .none,
                    animationDuration: 2.0
                )
            ])
        )
        .frame(height: 400)
    }
}
