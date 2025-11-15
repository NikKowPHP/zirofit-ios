import SwiftUI
import CloudKit

struct TextStylePreset: Identifiable, Codable, Equatable {
    // MARK: - Properties
    var id: UUID
    var name: String
    var fontName: String
    var fontSize: CGFloat
    var textColor: Color
    var backgroundColor: Color
    var shadow: TextShadow?
    var outline: TextOutline?
    var letterSpacing: CGFloat
    var lineSpacing: CGFloat
    var textAlignment: TextAlignment
    var opacity: Double
    var rotation: Double
    var scale: CGFloat
    var animationType: AnimationType
    var animationDuration: Double
    var animationDelay: Double
    var easing: TimingCurve
    var blendMode: BlendMode
    var isOnPath: Bool
    var pathData: Data?
    var isPathClosed: Bool
    var isFlipped: Bool
    var isUpsideDown: Bool
    var pathSpacing: CGFloat
    var pathTracking: CGFloat
    
    // CloudKit metadata
    var recordID: CKRecord.ID?
    var modificationDate: Date?
    var thumbnailData: Data?
    
    // MARK: - Initialization
    
    init(
        id: UUID = UUID(),
        name: String,
        fontName: String = "Avenir",
        fontSize: CGFloat = 24,
        textColor: Color = .white,
        backgroundColor: Color = .clear,
        shadow: TextShadow? = nil,
        outline: TextOutline? = nil,
        letterSpacing: CGFloat = 0,
        lineSpacing: CGFloat = 0,
        textAlignment: TextAlignment = .center,
        opacity: Double = 1.0,
        rotation: Double = 0,
        scale: CGFloat = 1.0,
        animationType: AnimationType = .none,
        animationDuration: Double = 1.0,
        animationDelay: Double = 0,
        easing: TimingCurve = .easeInOut,
        blendMode: BlendMode = .normal,
        isOnPath: Bool = false,
        pathData: Data? = nil,
        isPathClosed: Bool = true,
        isFlipped: Bool = false,
        isUpsideDown: Bool = false,
        pathSpacing: CGFloat = 0,
        pathTracking: CGFloat = 0.5,
        recordID: CKRecord.ID? = nil,
        modificationDate: Date? = nil,
        thumbnailData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.fontName = fontName
        self.fontSize = fontSize
        self.textColor = textColor
        self.backgroundColor = backgroundColor
        self.shadow = shadow
        self.outline = outline
        self.letterSpacing = letterSpacing
        self.lineSpacing = lineSpacing
        self.textAlignment = textAlignment
        self.opacity = opacity
        self.rotation = rotation
        self.scale = scale
        self.animationType = animationType
        self.animationDuration = animationDuration
        self.animationDelay = animationDelay
        self.easing = easing
        self.blendMode = blendMode
        self.isOnPath = isOnPath
        self.pathData = pathData
        self.isPathClosed = isPathClosed
        self.isFlipped = isFlipped
        self.isUpsideDown = isUpsideDown
        self.pathSpacing = pathSpacing
        self.pathTracking = pathTracking
        self.recordID = recordID
        self.modificationDate = modificationDate ?? Date()
        self.thumbnailData = thumbnailData
    }
    
    // Default presets
    static let `default` = TextStylePreset(
        name: "Default",
        fontSize: 24,
        fontName: "Avenir",
        textColor: .white,
        backgroundColor: .clear,
        letterSpacing: 0,
        lineSpacing: 1,
        textAlignment: .center
    )
    
    static let title = TextStylePreset(
        name: "Title",
        fontSize: 48,
        fontName: "Avenir-Heavy",
        textColor: .white,
        backgroundColor: .black.opacity(0.5),
        shadow: TextShadow(color: .black, radius: 3, offset: CGSize(width: 1, height: 1)),
        outline: nil,
        letterSpacing: 1,
        lineSpacing: 1.2,
        textAlignment: .center
    )
    
    static let subtitle = TextStylePreset(
        name: "Subtitle",
        fontSize: 32,
        fontName: "Avenir-Medium",
        textColor: .white,
        backgroundColor: .clear,
        shadow: TextShadow(color: .black, radius: 2, offset: CGSize(width: 1, height: 1)),
        outline: nil,
        letterSpacing: 0.5,
        lineSpacing: 1.1,
        textAlignment: .center
    )
    
    static let caption = TextStylePreset(
        name: "Caption",
        fontSize: 18,
        fontName: "Avenir-Light",
        textColor: .white,
        backgroundColor: .clear,
        shadow: TextShadow(color: .black, radius: 2, offset: CGSize(width: 1, height: 1)),
        outline: nil,
        letterSpacing: 0,
        lineSpacing: 1,
        textAlignment: .center
    )
    
    static let highlight = TextStylePreset(
        name: "Highlight",
        fontSize: 28,
        fontName: "Avenir-Black",
        textColor: .white,
        backgroundColor: .blue,
        shadow: TextShadow(color: .black, radius: 2, offset: CGSize(width: 1, height: 1)),
        outline: TextOutline(color: .white, width: 2),
        letterSpacing: 0,
        lineSpacing: 1,
        textAlignment: .center
    )
    
    static let allPresets: [TextStylePreset] = [.default, .title, .subtitle, .caption, .highlight]
}

extension Notification.Name {
    static let textStylePresetDidChange = Notification.Name("textStylePresetDidChange")
    static let textStylePresetsDidSync = Notification.Name("textStylePresetsDidSync")
}

struct TextShadow: Codable {
    var color: Color
    var radius: CGFloat
    var offset: CGSize
}

struct TextOutline: Codable {
    var color: Color
    var width: CGFloat
}

// MARK: - Text Template

struct TextTemplate: Identifiable, Codable {
    let id = UUID()
    var name: String
    var text: String
    var style: TextStylePreset
    var animation: AnimationPreset
    
    static let templates: [TextTemplate] = [
        TextTemplate(
            name: "Title + Subtitle",
            text: "Main Title\nSubtitle Text",
            style: .title,
            animation: .fadeIn
        ),
        TextTemplate(
            name: "Quote",
            text: "This is an inspiring quote that will appear on screen",
            style: TextStylePreset(
                name: "Quote Style",
                fontSize: 28,
                fontName: "Georgia-Italic",
                textColor: .white,
                backgroundColor: .black.opacity(0.5),
                shadow: TextShadow(color: .black, radius: 3, offset: CGSize(width: 1, 1)),
                outline: nil,
                letterSpacing: 0.5,
                lineSpacing: 1.2,
                textAlignment: .center
            ),
            animation: .typewriter
        ),
        TextTemplate(
            name: "Call to Action",
            text: "Swipe Up to Learn More",
            style: TextStylePreset(
                name: "CTA Style",
                fontSize: 24,
                fontName: "Avenir-Black",
                textColor: .white,
                backgroundColor: .blue,
                shadow: TextShadow(color: .black.opacity(0.5), radius: 2, offset: CGSize(width: 1, 1)),
                outline: nil,
                letterSpacing: 1,
                lineSpacing: 1,
                textAlignment: .center
            ),
            animation: .pulse
        )
    ]
}

// MARK: - Animation Presets

struct AnimationPreset: Identifiable, Codable {
    let id = UUID()
    var name: String
    var type: AnimationType
    var duration: Double
    var delay: Double
    var easing: EasingType
    
    // Default animation presets
    static let fadeIn = AnimationPreset(
        name: "Fade In",
        type: .fade,
        duration: 1.0,
        delay: 0,
        easing: .easeInOut
    )
    
    static let slideIn = AnimationPreset(
        name: "Slide In",
        type: .slide,
        duration: 1.0,
        delay: 0,
        easing: .easeOut
    )
    
    static let typewriter = AnimationPreset(
        name: "Typewriter",
        type: .typewriter,
        duration: 2.0,
        delay: 0,
        easing: .linear
    )
    
    static let pulse = AnimationPreset(
        name: "Pulse",
        type: .scale,
        duration: 1.5,
        delay: 0,
        easing: .easeInOut
    )
    
    static let allPresets: [AnimationPreset] = [.fadeIn, .slideIn, .typewriter, .pulse]
}
