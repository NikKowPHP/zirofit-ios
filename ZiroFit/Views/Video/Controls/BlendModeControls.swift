import SwiftUI

struct BlendModeControls: View {
    @Binding var blendMode: BlendMode
    @Binding var showAdvanced: Bool
    
    @State private var showBlendModePicker = false
    @State private var showOpacitySlider = false
    
    private let columns = [
        GridItem(.adaptive(minimum: 80, maximum: 100), spacing: 8)
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Text("Blend Mode")
                    .font(.headline)
                
                Spacer()
                
                // Toggle for advanced options
                Button(action: {
                    withAnimation {
                        showAdvanced.toggle()
                    }
                }) {
                    Label(
                        showAdvanced ? "Hide Advanced" : "Show Advanced",
                        systemImage: showAdvanced ? "chevron.up.circle" : "slider.horizontal.3"
                    )
                    .font(.caption)
                }
            }
            
            // Current selection
            HStack {
                Text(blendMode.name)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                // Preview swatch
                previewSwatch
                    .frame(width: 24, height: 24)
                    .cornerRadius(4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                    )
                    .onTapGesture {
                        showBlendModePicker.toggle()
                    }
            }
            
            if showAdvanced {
                // Opacity slider
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Opacity: \(Int(blendMode.opacity * 100))%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button(action: {
                            withAnimation {
                                showOpacitySlider.toggle()
                            }
                        }) {
                            Image(systemName: showOpacitySlider ? "chevron.up" : "slider.horizontal.3")
                                .font(.caption)
                        }
                    }
                    
                    if showOpacitySlider {
                        Slider(value: $blendMode.opacity, in: 0.1...1.0, step: 0.05) {
                            Text("Opacity")
                        } minimumValueLabel: {
                            Image(systemName: "eye.slash")
                                .font(.caption)
                        } maximumValueLabel: {
                            Image(systemName: "eye.fill")
                                .font(.caption)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.vertical, 4)
                
                // Blend mode categories
                if showBlendModePicker {
                    blendModeGrid
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }
            } else if showBlendModePicker {
                blendModeGrid
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
        .sheet(isPresented: $showBlendModePicker) {
            NavigationView {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Normal
                        Section(header: sectionHeader("Normal")) {
                            blendModeRow(.normal)
                        }
                        
                        // Darken
                        Section(header: sectionHeader("Darken")) {
                            blendModeRow(.darken)
                            blendModeRow(.multiply)
                            blendModeRow(.colorBurn)
                        }
                        
                        // Lighten
                        Section(header: sectionHeader("Lighten")) {
                            blendModeRow(.lighten)
                            blendModeRow(.screen)
                            blendModeRow(.colorDodge)
                        }
                        
                        // Contrast
                        Section(header: sectionHeader("Contrast")) {
                            blendModeRow(.overlay)
                            blendModeRow(.softLight)
                            blendModeRow(.hardLight)
                        }
                        
                        // Inversion
                        Section(header: sectionHeader("Inversion")) {
                            blendModeRow(.difference)
                            blendModeRow(.exclusion)
                        }
                        
                        // Component
                        Section(header: sectionHeader("Component")) {
                            blendModeRow(.hue)
                            blendModeRow(.saturation)
                            blendModeRow(.color)
                            blendModeRow(.luminosity)
                        }
                    }
                    .padding()
                }
                .navigationTitle("Blend Modes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            showBlendModePicker = false
                        }
                    }
                }
            }
        }
    }
    
    private var previewSwatch: some View {
        ZStack {
            // Checkerboard background
            CheckerboardView(rows: 4, columns: 4)
                .foregroundColor(Color(.systemGray5))
            
            // Gradient background
            LinearGradient(
                gradient: Gradient(colors: [.red, .blue, .green]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .blendMode(blendMode.blendMode)
            .opacity(blendMode.opacity)
            
            // Preview text
            Text("Aa")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.3), radius: 1, x: 0, y: 1)
        }
    }
    
    private var blendModeGrid: some View {
        VStack(spacing: 12) {
            // Quick selection grid
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(BlendMode.allBlendModes.prefix(6), id: \.id) { mode in
                    blendModeButton(mode)
                }
            }
            
            // Show more button
            Button(action: {
                showBlendModePicker = true
            }) {
                HStack {
                    Text("More Blend Modes")
                        .font(.caption)
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                }
                .foregroundColor(.accentColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(6)
            }
        }
        .padding(.top, 8)
    }
    
    private func blendModeButton(_ mode: BlendMode) -> some View {
        Button(action: {
            withAnimation {
                blendMode = mode
                showBlendModePicker = false
            }
        }) {
            VStack(spacing: 4) {
                ZStack {
                    // Checkerboard background
                    CheckerboardView(rows: 4, columns: 4)
                        .foregroundColor(Color(.systemGray5))
                    
                    // Color overlay
                    LinearGradient(
                        gradient: Gradient(colors: [.red, .blue]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .blendMode(mode.blendMode)
                    .opacity(mode.opacity)
                }
                .frame(height: 40)
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(blendMode.id == mode.id ? Color.accentColor : Color.clear, lineWidth: 2)
                )
                
                Text(mode.name)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundColor(blendMode.id == mode.id ? .accentColor : .primary)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func blendModeRow(_ mode: BlendMode) -> some View {
        Button(action: {
            blendMode = mode
            showBlendModePicker = false
        }) {
            HStack {
                // Preview
                ZStack {
                    // Checkerboard background
                    CheckerboardView(rows: 4, columns: 4)
                        .foregroundColor(Color(.systemGray5))
                    
                    // Color overlay
                    LinearGradient(
                        gradient: Gradient(colors: [.red, .blue]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .blendMode(mode.blendMode)
                    .opacity(mode.opacity)
                }
                .frame(width: 40, height: 40)
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(blendMode.id == mode.id ? Color.accentColor : Color.clear, lineWidth: 2)
                )
                
                // Name
                VStack(alignment: .leading) {
                    Text(mode.name)
                        .font(.subheadline)
                        .foregroundColor(blendMode.id == mode.id ? .accentColor : .primary)
                    
                    Text(blendModeDescription(mode.blendMode))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                .padding(.leading, 8)
                
                Spacer()
                
                // Checkmark if selected
                if blendMode.id == mode.id {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption)
            .foregroundColor(.secondary)
            .padding(.top, 8)
    }
    
    private func blendModeDescription(_ mode: SwiftUI.BlendMode) -> String {
        switch mode {
        case .normal: return "Default blending"
        case .multiply: return "Multiplies colors, darkening the result"
        case .screen: return "Lightens colors, opposite of multiply"
        case .overlay: return "Combines multiply and screen"
        case .darken: return "Keeps darker colors"
        case .lighten: return "Keeps lighter colors"
        case .colorDodge: return "Brightens base to reflect blend"
        case .colorBurn: return "Darkens base to reflect blend"
        case .softLight: return "Softens colors like a diffused light"
        case .hardLight: return "Intensifies colors like a harsh light"
        case .difference: return "Subtracts colors from each other"
        case .exclusion: return "Similar to difference but lower contrast"
        case .hue: return "Preserves hue of blend and luminosity of base"
        case .saturation: return "Preserves saturation of blend and hue/luminosity of base"
        case .color: "Preserves hue/saturation of blend and luminosity of base"
        case .luminosity: "Preserves luminosity of blend and hue/saturation of base"
        @unknown default: return ""
        }
    }
}

// MARK: - Checkerboard View for Transparency

struct CheckerboardView: View {
    let rows: Int
    let columns: Int
    
    var body: some View {
        GeometryReader { geometry in
            let squareSize = CGSize(
                width: geometry.size.width / CGFloat(columns),
                height: geometry.size.height / CGFloat(rows)
            )
            
            ZStack {
                // White background
                Color.white
                
                // Checker pattern
                ForEach(0..<rows, id: \.self) { row in
                    ForEach(0..<columns, id: \.self) { column in
                        if (row + column).isMultiple(of: 2) {
                            Rectangle()
                                .fill(Color(.systemGray5))
                                .frame(width: squareSize.width, height: squareSize.height)
                                .offset(
                                    x: CGFloat(column) * squareSize.width,
                                    y: CGFloat(row) * squareSize.height
                                )
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct BlendModeControls_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            BlendModeControls(
                blendMode: .constant(.normal),
                showAdvanced: .constant(true)
            )
            .padding()
            
            Spacer()
        }
        .previewLayout(.sizeThatFits)
    }
}
