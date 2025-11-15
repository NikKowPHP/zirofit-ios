import Foundation
import WatermelonDB

extension TextStylePreset: Model {
    // MARK: - WatermelonDB Model
    
    public static var table: String { "text_style_presets" }
    
    public var id: String { _id }
    
    @Field public var _id: String
    @Field public var name: String
    @Field public var fontName: String
    @Field public var fontSize: Double
    @Field public var textColorData: Data
    @Field public var backgroundColorData: Data
    @Field public var shadowData: Data?
    @Field public var outlineData: Data?
    @Field public var letterSpacing: Double
    @Field public var lineSpacing: Double
    @Field public var textAlignmentRaw: String
    @Field public var opacity: Double
    @Field public var rotation: Double
    @Field public var scale: Double
    @Field public var animationType: String
    @Field public var animationDuration: Double
    @Field public var animationDelay: Double
    @Field public var easingRaw: String
    @Field public var blendModeRaw: String
    @Field public var isOnPath: Bool
    @Field public var pathData: Data?
    @Field public var isPathClosed: Bool
    @Field public var isFlipped: Bool
    @Field public var isUpsideDown: Bool
    @Field public var pathSpacing: Double
    @Field public var pathTracking: Double
    @Field public var thumbnailData: Data?
    @Field public var isSynced: Bool
    @Field public var updatedAt: Double
    @Field public var createdAt: Double
    
    // MARK: - Initialization
    
    public init(row: Row) throws {
        _id = try row.value("id")
        name = try row.value("name")
        fontName = try row.value("fontName")
        fontSize = try row.value("fontSize")
        textColorData = try row.value("textColorData")
        backgroundColorData = try row.value("backgroundColorData")
        shadowData = try? row.value("shadowData")
        outlineData = try? row.value("outlineData")
        letterSpacing = try row.value("letterSpacing")
        lineSpacing = try row.value("lineSpacing")
        textAlignmentRaw = try row.value("textAlignmentRaw")
        opacity = try row.value("opacity")
        rotation = try row.value("rotation")
        scale = try row.value("scale")
        animationType = try row.value("animationType")
        animationDuration = try row.value("animationDuration")
        animationDelay = try row.value("animationDelay")
        easingRaw = try row.value("easingRaw")
        blendModeRaw = try row.value("blendModeRaw")
        isOnPath = try row.value("isOnPath")
        pathData = try? row.value("pathData")
        isPathClosed = try row.value("isPathClosed")
        isFlipped = try row.value("isFlipped")
        isUpsideDown = try row.value("isUpsideDown")
        pathSpacing = try row.value("pathSpacing")
        pathTracking = try row.value("pathTracking")
        thumbnailData = try? row.value("thumbnailData")
        isSynced = try row.value("isSynced")
        updatedAt = try row.value("updatedAt")
        createdAt = try row.value("createdAt")
    }
    
    // MARK: - Public Methods
    
    public func encode(to container: inout PersistenceContainer) {
        container["id"] = _id
        container["name"] = name
        container["fontName"] = fontName
        container["fontSize"] = fontSize
        container["textColorData"] = textColorData
        container["backgroundColorData"] = backgroundColorData
        container["shadowData"] = shadowData
        container["outlineData"] = outlineData
        container["letterSpacing"] = letterSpacing
        container["lineSpacing"] = lineSpacing
        container["textAlignmentRaw"] = textAlignmentRaw
        container["opacity"] = opacity
        container["rotation"] = rotation
        container["scale"] = scale
        container["animationType"] = animationType
        container["animationDuration"] = animationDuration
        container["animationDelay"] = animationDelay
        container["easingRaw"] = easingRaw
        container["blendModeRaw"] = blendModeRaw
        container["isOnPath"] = isOnPath
        container["pathData"] = pathData
        container["isPathClosed"] = isPathClosed
        container["isFlipped"] = isFlipped
        container["isUpsideDown"] = isUpsideDown
        container["pathSpacing"] = pathSpacing
        container["pathTracking"] = pathTracking
        container["thumbnailData"] = thumbnailData
        container["isSynced"] = isSynced
        container["updatedAt"] = updatedAt
        container["createdAt"] = createdAt
    }
    
    // MARK: - Static Methods
    
    public static func migrations() -> [Database.Migration] {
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

// MARK: - Helpers

extension TextStylePreset {
    var textAlignment: TextAlignment {
        get { TextAlignment(rawValue: textAlignmentRaw) ?? .center }
        set { textAlignmentRaw = newValue.rawValue }
    }
    
    var easing: TimingCurve {
        get { TimingCurve(rawValue: easingRaw) ?? .easeInOut }
        set { easingRaw = newValue.rawValue }
    }
    
    var blendMode: BlendMode {
        get { BlendMode(rawValue: blendModeRaw) ?? .normal }
        set { blendModeRaw = newValue.rawValue }
    }
}
