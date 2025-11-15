import SwiftUI

/// Represents a blend mode that can be applied to text and its background
text-overlay {
    struct BlendMode: Identifiable, Codable, Equatable, Hashable {
        let id = UUID()
        var name: String
        var blendMode: SwiftUI.BlendMode
        var opacity: Double
        
        // Default blend modes
        static let normal = BlendMode(name: "Normal", blendMode: .normal, opacity: 1.0)
        static let multiply = BlendMode(name: "Multiply", blendMode: .multiply, opacity: 1.0)
        static let screen = BlendMode(name: "Screen", blendMode: .screen, opacity: 1.0)
        static let overlay = BlendMode(name: "Overlay", blendMode: .overlay, opacity: 1.0)
        static let darken = BlendMode(name: "Darken", blendMode: .darken, opacity: 1.0)
        static let lighten = BlendMode(name: "Lighten", blendMode: .lighten, opacity: 1.0)
        static let colorDodge = BlendMode(name: "Color Dodge", blendMode: .colorDodge, opacity: 0.8)
        static let colorBurn = BlendMode(name: "Color Burn", blendMode: .colorBurn, opacity: 0.8)
        static let softLight = BlendMode(name: "Soft Light", blendMode: .softLight, opacity: 1.0)
        static let hardLight = BlendMode(name: "Hard Light", blendMode: .hardLight, opacity: 1.0)
        static let difference = BlendMode(name: "Difference", blendMode: .difference, opacity: 1.0)
        static let exclusion = BlendMode(name: "Exclusion", blendMode: .exclusion, opacity: 1.0)
        static let hue = BlendMode(name: "Hue", blendMode: .hue, opacity: 1.0)
        static let saturation = BlendMode(name: "Saturation", blendMode: .saturation, opacity: 1.0)
        static let color = BlendMode(name: "Color", blendMode: .color, opacity: 1.0)
        static let luminosity = BlendMode(name: "Luminosity", blendMode: .luminosity, opacity: 1.0)
        
        static let allBlendModes: [BlendMode] = [
            .normal, .multiply, .screen, .overlay,
            .darken, .lighten, .colorDodge, .colorBurn,
            .softLight, .hardLight, .difference, .exclusion,
            .hue, .saturation, .color, .luminosity
        ]
        
        // MARK: - Codable
        
        private enum CodingKeys: String, CodingKey {
            case name, blendMode, opacity
        }
        
        init(name: String, blendMode: SwiftUI.BlendMode, opacity: Double = 1.0) {
            self.name = name
            self.blendMode = blendMode
            self.opacity = opacity
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            opacity = try container.decode(Double.self, forKey: .opacity)
            
            // Decode blend mode
            let blendModeString = try container.decode(String.self, forKey: .blendMode)
            if let mode = SwiftUI.BlendMode.allCases.first(where: { "\($0)" == blendModeString }) {
                blendMode = mode
            } else {
                blendMode = .normal
            }
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(name, forKey: .name)
            try container.encode("\(blendMode)", forKey: .blendMode)
            try container.encode(opacity, forKey: .opacity)
        }
        
        // MARK: - Hashable
        
        func hash(into hasher: inout Hasher) {
            hasher.combine(id)
        }
        
        static func == (lhs: BlendMode, rhs: BlendMode) -> Bool {
            lhs.id == rhs.id
        }
    }
}

// MARK: - Extension for SwiftUI.BlendMode

extension SwiftUI.BlendMode: CaseIterable {
    public static var allCases: [SwiftUI.BlendMode] {
        return [
            .normal, .multiply, .screen, .overlay,
            .darken, .lighten, .colorDodge, .colorBurn,
            .softLight, .hardLight, .difference, .exclusion,
            .hue, .saturation, .color, .luminosity
        ]
    }
}

// MARK: - Preview

struct BlendMode_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            Text("Blend Mode Preview")
                .font(.title)
                .padding()
            
            ScrollView {
                VStack(spacing: 20) {
                    ForEach(BlendMode.allBlendModes.chunked(into: 2), id: \.self) { row in
                        HStack(spacing: 20) {
                            ForEach(row, id: \.id) { mode in
                                blendModePreview(mode: mode)
                            }
                        }
                    }
                }
                .padding()
            }
        }
    }
    
    static func blendModePreview(mode: BlendMode) -> some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [.red, .blue]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(width: 150, height: 100)
            .cornerRadius(8)
            
            // Text with blend mode
            Text(mode.name)
                .font(.headline)
                .foregroundColor(.white)
                .padding(8)
                .background(
                    Color.blue
                        .blendMode(mode.blendMode)
                        .opacity(mode.opacity)
                )
                .cornerRadius(4)
        }
    }
}

// MARK: - Helper Extension

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}
