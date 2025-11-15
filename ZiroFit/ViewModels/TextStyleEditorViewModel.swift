import SwiftUI
import Combine

@MainActor
final class TextStyleEditorViewModel: ObservableObject {
    // MARK: - Types
    
    typealias SaveHandler = (TextStylePreset) -> Void
    typealias DeleteHandler = () -> Void
    
    enum QuickStyle {
        case title, subtitle, body, caption, custom(TextStylePreset)
    }
    
    // MARK: - Published Properties
    
    // Basic Properties
    @Published var name: String
    @Published var fontName: String
    @Published var fontSize: CGFloat
    @Published var textColor: Color
    @Published var backgroundColor: Color
    @Published var backgroundOpacity: Double
    @Published var textAlignment: TextAlignment
    @Published var letterSpacing: CGFloat
    @Published var lineSpacing: CGFloat
    @Published var opacity: Double
    @Published var scale: CGFloat
    @Published var rotation: Double
    
    // Shadow Properties
    @Published var hasShadow: Bool
    @Published var shadowColor: Color
    @Published var shadowOpacity: Double
    @Published var shadowRadius: CGFloat
    @Published var shadowOffset: CGSize
    
    // Animation Properties
    @Published var animationType: AnimationType
    @Published var animationDuration: Double
    @Published var animationDelay: Double
    @Published var easing: TimingCurve
    
    // State
    @Published private(set) var isSaving = false
    @Published private(set) var error: Error?
    
    // Callbacks
    private let onSave: SaveHandler
    private let onDelete: DeleteHandler
    
    // Original values for change tracking
    private let originalPreset: TextStylePreset
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var hasChanges: Bool {
        currentPreset != originalPreset
    }
    
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    var isExistingPreset: Bool {
        !originalPreset.id.isEmpty
    }
    
    // MARK: - Initialization
    
    init(
        preset: TextStylePreset = .init(
            name: "",
            fontName: "Avenir",
            fontSize: 17,
            textColor: .primary,
            backgroundColor: .clear,
            textAlignment: .leading,
            opacity: 1.0,
            scale: 1.0
        ),
        onSave: @escaping SaveHandler,
        onDelete: @escaping DeleteHandler
    ) {
        self.originalPreset = preset
        self.onSave = onSave
        self.onDelete = onDelete
        
        // Initialize properties from preset
        self.name = preset.name
        self.fontName = preset.fontName
        self.fontSize = preset.fontSize
        self.textColor = preset.textColor
        self.backgroundColor = preset.backgroundColor
        self.backgroundOpacity = preset.backgroundColor.cgColor?.alpha ?? 1.0
        self.textAlignment = preset.textAlignment
        self.letterSpacing = preset.letterSpacing
        self.lineSpacing = preset.lineSpacing
        self.opacity = preset.opacity
        self.scale = preset.scale
        self.rotation = preset.rotation
        
        // Shadow
        if let shadow = preset.shadow {
            self.hasShadow = true
            self.shadowColor = shadow.color
            self.shadowOpacity = shadow.color.cgColor?.alpha ?? 0.5
            self.shadowRadius = shadow.radius
            self.shadowOffset = shadow.offset
        } else {
            self.hasShadow = false
            self.shadowColor = .black
            self.shadowOpacity = 0.5
            self.shadowRadius = 5
            self.shadowOffset = .zero
        }
        
        // Animation
        self.animationType = preset.animationType
        self.animationDuration = preset.animationDuration
        self.animationDelay = preset.animationDelay
        self.easing = preset.easing
        
        // Update background color when opacity changes
        $backgroundOpacity
            .sink { [weak self] opacity in
                guard let self = self else { return }
                let color = self.backgroundColor
                self.backgroundColor = color.opacity(opacity)
            }
            .store(in: &cancellables)
        
        // Update shadow color when opacity changes
        $shadowOpacity
            .sink { [weak self] opacity in
                guard let self = self else { return }
                let color = self.shadowColor
                self.shadowColor = color.opacity(opacity)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    func save() {
        guard isValid else { return }
        isSaving = true
        
        var preset = currentPreset
        onSave(preset)
        
        isSaving = false
    }
    
    func delete() {
        onDelete()
    }
    
    func applyQuickStyle(_ style: QuickStyle) {
        switch style {
        case .title:
            updateStyle(
                fontName: "Avenir-Black",
                fontSize: 24,
                textColor: .primary,
                letterSpacing: 0,
                lineSpacing: 1.2
            )
            
        case .subtitle:
            updateStyle(
                fontName: "Avenir-Medium",
                fontSize: 18,
                textColor: .secondary,
                letterSpacing: 0.5,
                lineSpacing: 1.3
            )
            
        case .body:
            updateStyle(
                fontName: "Avenir",
                fontSize: 16,
                textColor: .primary,
                letterSpacing: 0.2,
                lineSpacing: 1.4
            )
            
        case .caption:
            updateStyle(
                fontName: "Avenir-Light",
                fontSize: 14,
                textColor: .secondary,
                letterSpacing: 0.5,
                lineSpacing: 1.5
            )
            
        case .custom(let preset):
            self.name = preset.name
            self.fontName = preset.fontName
            self.fontSize = preset.fontSize
            self.textColor = preset.textColor
            self.textAlignment = preset.textAlignment
            self.letterSpacing = preset.letterSpacing
            self.lineSpacing = preset.lineSpacing
            self.opacity = preset.opacity
            self.scale = preset.scale
            self.rotation = preset.rotation
            
            if let shadow = preset.shadow {
                self.hasShadow = true
                self.shadowColor = shadow.color
                self.shadowRadius = shadow.radius
                self.shadowOffset = shadow.offset
            } else {
                self.hasShadow = false
            }
            
            self.animationType = preset.animationType
            self.animationDuration = preset.animationDuration
            self.animationDelay = preset.animationDelay
            self.easing = preset.easing
        }
    }
    
    // MARK: - Private Methods
    
    private var currentPreset: TextStylePreset {
        var preset = originalPreset
        
        // Update basic properties
        preset.name = name
        preset.fontName = fontName
        preset.fontSize = fontSize
        preset.textColor = textColor
        preset.backgroundColor = backgroundColor.opacity(backgroundOpacity)
        preset.textAlignment = textAlignment
        preset.letterSpacing = letterSpacing
        preset.lineSpacing = lineSpacing
        preset.opacity = opacity
        preset.scale = scale
        preset.rotation = rotation
        
        // Update shadow
        if hasShadow {
            preset.shadow = TextShadow(
                color: shadowColor.opacity(shadowOpacity),
                radius: shadowRadius,
                offset: shadowOffset
            )
        } else {
            preset.shadow = nil
        }
        
        // Update animation
        preset.animationType = animationType
        preset.animationDuration = animationDuration
        preset.animationDelay = animationDelay
        preset.easing = easing
        
        return preset
    }
    
    private func updateStyle(
        fontName: String,
        fontSize: CGFloat,
        textColor: Color,
        letterSpacing: CGFloat,
        lineSpacing: CGFloat
    ) {
        withAnimation {
            self.fontName = fontName
            self.fontSize = fontSize
            self.textColor = textColor
            self.letterSpacing = letterSpacing
            self.lineSpacing = lineSpacing
        }
    }
}

// MARK: - Extensions

extension TextAlignment: CaseIterable {
    public static var allCases: [TextAlignment] {
        [.leading, .center, .trailing]
    }
    
    var displayName: String {
        switch self {
        case .leading: return "Leading"
        case .center: return "Center"
        case .trailing: return "Trailing"
        }
    }
}

extension AnimationType {
    var displayName: String {
        switch self {
        case .none: return "None"
        case .fade: return "Fade"
        case .slide: return "Slide"
        case .scale: return "Scale"
        case .bounce: return "Bounce"
        case .rotate: return "Rotate"
        }
    }
}

extension TimingCurve {
    var displayName: String {
        switch self {
        case .linear: return "Linear"
        case .easeIn: return "Ease In"
        case .easeOut: return "Ease Out"
        case .easeInOut: return "Ease In Out"
        case .spring: return "Spring"
        }
    }
}
