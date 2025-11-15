import Foundation
import WatermelonDB

@Model(tableName: "text_style_presets")
final class TextStylePresetModel: Model {
    @Field var id: String = ""
    @Field var name: String = ""
    @Field var fontName: String = "Avenir"
    @Field var fontSize: Double = 24
    @Field var textColorData: Data?
    @Field var backgroundColorData: Data?
    @Field var shadowData: Data?
    @Field var outlineData: Data?
    @Field var letterSpacing: Double = 0
    @Field var lineSpacing: Double = 1
    @Field var textAlignmentRaw: String = "center"
    @Field var opacity: Double = 1.0
    @Field var rotation: Double = 0
    @Field var scale: Double = 1.0
    @Field var animationType: String = "none"
    @Field var animationDuration: Double = 0.5
    @Field var animationDelay: Double = 0
    @Field var easingRaw: String = "easeInOut"
    @Field var blendModeRaw: String = "normal"
    @Field var isOnPath: Bool = false
    @Field var pathData: Data?
    @Field var isPathClosed: Bool = true
    @Field var isFlipped: Bool = false
    @Field var isUpsideDown: Bool = false
    @Field var pathSpacing: Double = 0
    @Field var pathTracking: Double = 0.5
    @Field var thumbnailData: Data?
    @Field var isSynced: Bool = false
    @Field var updatedAt: Double = Date().timeIntervalSince1970
    @Field var createdAt: Double = Date().timeIntervalSince1970
    
    // MARK: - Initialization
    
    override init() {
        super.init()
    }
    
    // MARK: - Model Configuration
    
    override class var table: String {
        return "text_style_presets"
    }
    
    // MARK: - Conversion Helpers
    
    func toPreset() -> TextStylePreset? {
        guard let id = UUID(uuidString: id) else { return nil }
        
        // Convert Data back to proper types
        let textColor: Color = (try? JSONDecoder().decode(Color.self, from: textColorData ?? Data())) ?? .white
        let backgroundColor: Color = (try? JSONDecoder().decode(Color.self, from: backgroundColorData ?? Data())) ?? .clear
        let shadow: TextShadow? = (try? JSONDecoder().decode(TextShadow?.self, from: shadowData ?? Data()))
        let outline: TextOutline? = (try? JSONDecoder().decode(TextOutline?.self, from: outlineData ?? Data()))
        let textAlignment = TextAlignment(rawValue: textAlignmentRaw) ?? .center
        let easing = TimingCurve(rawValue: easingRaw) ?? .easeInOut
        let blendMode = BlendMode(rawValue: blendModeRaw) ?? .normal
        
        return TextStylePreset(
            id: id,
            name: name,
            fontName: fontName,
            fontSize: CGFloat(fontSize),
            textColor: textColor,
            backgroundColor: backgroundColor,
            shadow: shadow,
            outline: outline,
            letterSpacing: CGFloat(letterSpacing),
            lineSpacing: CGFloat(lineSpacing),
            textAlignment: textAlignment,
            opacity: opacity,
            rotation: rotation,
            scale: CGFloat(scale),
            animationType: AnimationType(rawValue: animationType) ?? .none,
            animationDuration: animationDuration,
            animationDelay: animationDelay,
            easing: easing,
            blendMode: blendMode,
            isOnPath: isOnPath,
            pathData: pathData,
            isPathClosed: isPathClosed,
            isFlipped: isFlipped,
            isUpsideDown: isUpsideDown,
            pathSpacing: CGFloat(pathSpacing),
            pathTracking: CGFloat(pathTracking),
            modificationDate: Date(timeIntervalSince1970: updatedAt),
            thumbnailData: thumbnailData
        )
    }
    
    static func from(preset: TextStylePreset) -> TextStylePresetModel {
        let model = TextStylePresetModel()
        model.id = preset.id.uuidString
        model.name = preset.name
        model.fontName = preset.fontName
        model.fontSize = Double(preset.fontSize)
        
        // Convert to Data for storage
        model.textColorData = try? JSONEncoder().encode(preset.textColor)
        model.backgroundColorData = try? JSONEncoder().encode(preset.backgroundColor)
        model.shadowData = try? JSONEncoder().encode(preset.shadow)
        model.outlineData = try? JSONEncoder().encode(preset.outline)
        
        model.letterSpacing = Double(preset.letterSpacing)
        model.lineSpacing = Double(preset.lineSpacing)
        model.textAlignmentRaw = preset.textAlignment.rawValue
        model.opacity = preset.opacity
        model.rotation = preset.rotation
        model.scale = Double(preset.scale)
        model.animationType = preset.animationType.rawValue
        model.animationDuration = preset.animationDuration
        model.animationDelay = preset.animationDelay
        model.easingRaw = preset.easing.rawValue
        model.blendModeRaw = preset.blendMode.rawValue
        model.isOnPath = preset.isOnPath
        model.pathData = preset.pathData
        model.isPathClosed = preset.isPathClosed
        model.isFlipped = preset.isFlipped
        model.isUpsideDown = preset.isUpsideDown
        model.pathSpacing = Double(preset.pathSpacing)
        model.pathTracking = Double(preset.pathTracking)
        model.thumbnailData = preset.thumbnailData
        model.updatedAt = Date().timeIntervalSince1970
        
        return model
    }
}

// MARK: - Database Migrations

extension TextStylePresetModel {
    static func migrations() -> [Database.Migration] {
        return [
            Migration(
                toVersion: 1,
                steps: [
                    .createTable(
                        name: "text_style_presets",
                        columns: [
                            .init(name: "id", type: .text, isPrimaryKey: true),
                            .init(name: "name", type: .text),
                            .init(name: "fontName", type: .text, defaultValue: "Avenir"),
                            .init(name: "fontSize", type: .real, defaultValue: "24"),
                            .init(name: "textColorData", type: .blob),
                            .init(name: "backgroundColorData", type: .blob),
                            .init(name: "shadowData", type: .blob, isOptional: true),
                            .init(name: "outlineData", type: .blob, isOptional: true),
                            .init(name: "letterSpacing", type: .real, defaultValue: "0"),
                            .init(name: "lineSpacing", type: .real, defaultValue: "1"),
                            .init(name: "textAlignmentRaw", type: .text, defaultValue: "'center'"),
                            .init(name: "opacity", type: .real, defaultValue: "1.0"),
                            .init(name: "rotation", type: .real, defaultValue: "0"),
                            .init(name: "scale", type: .real, defaultValue: "1.0"),
                            .init(name: "animationType", type: .text, defaultValue: "'none'"),
                            .init(name: "animationDuration", type: .real, defaultValue: "0.5"),
                            .init(name: "animationDelay", type: .real, defaultValue: "0"),
                            .init(name: "easingRaw", type: .text, defaultValue: "'easeInOut'"),
                            .init(name: "blendModeRaw", type: .text, defaultValue: "'normal'"),
                            .init(name: "isOnPath", type: .integer, defaultValue: "0"),
                            .init(name: "pathData", type: .blob, isOptional: true),
                            .init(name: "isPathClosed", type: .integer, defaultValue: "1"),
                            .init(name: "isFlipped", type: .integer, defaultValue: "0"),
                            .init(name: "isUpsideDown", type: .integer, defaultValue: "0"),
                            .init(name: "pathSpacing", type: .real, defaultValue: "0"),
                            .init(name: "pathTracking", type: .real, defaultValue: "0.5"),
                            .init(name: "thumbnailData", type: .blob, isOptional: true),
                            .init(name: "isSynced", type: .integer, defaultValue: "0"),
                            .init(name: "updatedAt", type: .real),
                            .init(name: "createdAt", type: .real)
                        ]
                    )
                ]
            )
        ]
    }
}
