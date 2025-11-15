import SwiftUI

struct TextOnPathView: View {
    var text: String
    var font: Font
    var textColor: Color
    var path: Path
    var isClosed: Bool
    var spacing: CGFloat
    var isFlipped: Bool
    var isUpsideDown: Bool
    var tracking: CGFloat
    
    @State private var glyphs: [(glyph: Glyph, position: CGPoint, angle: Angle)] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(0..<glyphs.count, id: \.self) { index in
                    let glyph = glyphs[index]
                    Text(String(glyph.char))
                        .font(font)
                        .foregroundColor(textColor)
                        .position(glyph.position)
                        .rotationEffect(glyph.angle, anchor: .center)
                        .offset(x: 0, y: isUpsideDown ? -glyph.boundingBox.height/2 : glyph.boundingBox.height/2)
                }
            }
            .onAppear {
                layoutGlyphs(in: geometry.size)
            }
            .onChange(of: text) { _ in
                layoutGlyphs(in: geometry.size)
            }
            .onChange(of: geometry.size) { _ in
                layoutGlyphs(in: geometry.size)
            }
        }
    }
    
    private func layoutGlyphs(in size: CGSize) {
        guard !text.isEmpty else {
            glyphs = []
            return
        }
        
        // Get glyphs from the text
        let uiFont = font.uiFont
        let attributedString = NSAttributedString(
            string: text,
            attributes: [.font: uiFont, .kern: tracking]
        )
        
        let line = CTLineCreateWithAttributedString(attributedString)
        guard let runs = CTLineGetGlyphRuns(line) as? [CTRun] else { return }
        
        var newGlyphs: [Glyph] = []
        
        // Extract all glyphs with their positions and advances
        for run in runs {
            let glyphCount = CTRunGetGlyphCount(run)
            let range = CFRange(location: 0, length: glyphCount)
            
            var glyphs = [CGGlyph](repeating: 0, count: glyphCount)
            CTRunGetGlyphs(run, range, &glyphs)
            
            var positions = [CGPoint](repeating: .zero, count: glyphCount)
            CTRunGetPositions(run, range, &positions)
            
            var advances = [CGSize](repeating: .zero, count: glyphCount)
            CTRunGetAdvances(run, range, &advances)
            
            let stringRange = CTRunGetStringRange(run)
            
            for i in 0..<glyphCount {
                let charIndex = stringRange.location + i
                guard charIndex < text.count else { continue }
                
                let charIndexInString = text.index(text.startIndex, offsetBy: charIndex)
                let char = text[charIndexInString]
                
                // Get the bounding box for the glyph
                var boundingBox = CGRect.zero
                withUnsafePointer(to: glyphs[i]) { glyphPointer in
                    CTFontGetBoundingRectsForGlyphs(
                        uiFont,
                        .default,
                        glyphPointer,
                        &boundingBox,
                        1
                    )
                }
                
                // Adjust for the current position and tracking
                let adjustedPosition = CGPoint(
                    x: positions[i].x + (i > 0 ? advances[i-1].width : 0) + (tracking * CGFloat(i)),
                    y: positions[i].y
                )
                
                newGlyphs.append(Glyph(
                    char: char,
                    cgGlyph: glyphs[i],
                    position: adjustedPosition,
                    advance: advances[i],
                    boundingBox: boundingBox
                ))
            }
        }
        
        // Calculate total text width for centering
        let totalTextWidth = newGlyphs.last?.position.x ?? 0 + (newGlyphs.last?.advance.width ?? 0)
        
        // Get the path metrics
        let pathLength = path.length
        let pathCenter = path.boundingRect.center
        
        // Calculate the starting offset to center the text on the path
        let startOffset = (pathLength - totalTextWidth) / 2
        
        // Position each glyph along the path
        var positionedGlyphs: [(Glyph, CGPoint, Angle)] = []
        var currentOffset: CGFloat = startOffset
        
        for glyph in newGlyphs {
            let glyphWidth = glyph.advance.width
            let glyphCenter = currentOffset + glyphWidth / 2
            
            // Get the point and angle at the current position along the path
            let (point, angle) = path.pointAndAngle(at: glyphCenter, totalLength: pathLength)
            
            // Apply flip if needed
            let finalAngle = isFlipped ? angle + .degrees(180) : angle
            
            positionedGlyphs.append((glyph, point, finalAngle))
            
            // Move to the next glyph position
            currentOffset += glyphWidth + spacing
        }
        
        // Center the glyphs on the path
        let textBoundingBox = positionedGlyphs.reduce(CGRect.null) { $0.union(CGRect(origin: $1.1, size: .zero)) }
        let offset = CGPoint(
            x: (size.width - textBoundingBox.width) / 2 - textBoundingBox.minX,
            y: (size.height - textBoundingBox.height) / 2 - textBoundingBox.minY
        )
        
        // Apply the offset to center the text
        self.glyphs = positionedGlyphs.map { glyph, position, angle in
            (glyph, CGPoint(x: position.x + offset.x, y: position.y + offset.y), angle)
        }
    }
    
    private struct Glyph {
        let char: Character
        let cgGlyph: CGGlyph
        let position: CGPoint
        let advance: CGSize
        let boundingBox: CGRect
    }
}

// MARK: - Path Extension for Point and Angle Calculation

extension Path {
    var length: CGFloat {
        var total: CGFloat = 0
        var currentPoint: CGPoint = .zero
        var firstPoint: CGPoint = .zero
        
        self.forEach { element in
            switch element {
            case .move(to: let point):
                currentPoint = point
                if firstPoint == .zero {
                    firstPoint = point
                }
            case .line(to: let to):
                total += distance(from: currentPoint, to: to)
                currentPoint = to
            case .curve(let to, let control1, let control2):
                total += bezierLength(
                    from: currentPoint,
                    to: to,
                    control1: control1,
                    control2: control2
                )
                currentPoint = to
            case .quadCurve(let to, let control):
                total += quadBezierLength(
                    from: currentPoint,
                    to: to,
                    control: control
                )
                currentPoint = to
            case .closeSubpath:
                total += distance(from: currentPoint, to: firstPoint)
                currentPoint = firstPoint
            }
        }
        
        return total
    }
    
    func pointAndAngle(at length: CGFloat, totalLength: CGFloat) -> (CGPoint, Angle) {
        var currentLength: CGFloat = 0
        var currentPoint: CGPoint = .zero
        var previousPoint: CGPoint = .zero
        var firstPoint: CGPoint = .zero
        
        // If the path is empty, return a default point
        guard !self.isEmpty else {
            return (.zero, .zero)
        }
        
        for element in self {
            var segmentLength: CGFloat = 0
            var segmentPoints: [CGPoint] = []
            var segmentEndPoint: CGPoint = currentPoint
            
            switch element {
            case .move(to: let to):
                currentPoint = to
                if firstPoint == .zero {
                    firstPoint = to
                }
                continue
                
            case .line(to: let to):
                segmentLength = distance(from: currentPoint, to: to)
                segmentPoints = [currentPoint, to]
                segmentEndPoint = to
                
            case .curve(let to, let control1, let control2):
                segmentLength = bezierLength(from: currentPoint, to: to, control1: control1, control2: control2)
                segmentPoints = bezierPoints(from: currentPoint, to: to, control1: control1, control2: control2)
                segmentEndPoint = to
                
            case .quadCurve(let to, let control):
                segmentLength = quadBezierLength(from: currentPoint, to: to, control: control)
                segmentPoints = quadBezierPoints(from: currentPoint, to: to, control: control)
                segmentEndPoint = to
                
            case .closeSubpath:
                segmentLength = distance(from: currentPoint, to: firstPoint)
                segmentPoints = [currentPoint, firstPoint]
                segmentEndPoint = firstPoint
            }
            
            // Check if the desired length is within this segment
            if currentLength + segmentLength >= length {
                let remainingLength = length - currentLength
                let t = remainingLength / segmentLength
                
                if segmentPoints.count == 2 {
                    // Linear interpolation for line segments
                    let point = CGPoint(
                        x: currentPoint.x + (segmentEndPoint.x - currentPoint.x) * t,
                        y: currentPoint.y + (segmentEndPoint.y - currentPoint.y) * t
                    )
                    
                    // Calculate angle
                    let angle = atan2(
                        segmentEndPoint.y - currentPoint.y,
                        segmentEndPoint.x - currentPoint.x
                    )
                    
                    return (point, .radians(Double(angle)))
                } else if segmentPoints.count > 2 {
                    // For curves, find the closest point in our sampled points
                    let pointIndex = min(Int(t * CGFloat(segmentPoints.count - 1)), segmentPoints.count - 2)
                    let p1 = segmentPoints[pointIndex]
                    let p2 = segmentPoints[pointIndex + 1]
                    
                    // Calculate angle based on the direction between two closest points
                    let angle = atan2(p2.y - p1.y, p2.x - p1.x)
                    
                    // Interpolate between the two closest points for smoother movement
                    let segmentT = (t * CGFloat(segmentPoints.count - 1)).truncatingRemainder(dividingBy: 1)
                    let point = CGPoint(
                        x: p1.x + (p2.x - p1.x) * segmentT,
                        y: p1.y + (p2.y - p1.y) * segmentT
                    )
                    
                    return (point, .radians(Double(angle)))
                }
            }
            
            currentLength += segmentLength
            previousPoint = currentPoint
            currentPoint = segmentEndPoint
        }
        
        // If we reach here, return the last point and angle
        let angle = atan2(
            currentPoint.y - previousPoint.y,
            currentPoint.x - previousPoint.x
        )
        
        return (currentPoint, .radians(Double(angle)))
    }
    
    private func distance(from p1: CGPoint, to p2: CGPoint) -> CGFloat {
        return hypot(p2.x - p1.x, p2.y - p1.y)
    }
    
    private func bezierLength(from p0: CGPoint, to p3: CGPoint, control1 p1: CGPoint, control2 p2: CGPoint) -> CGFloat {
        // Simple approximation by sampling points along the curve
        let steps = 20
        var length: CGFloat = 0
        var lastPoint = p0
        
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let point = bezierPoint(t: t, p0: p0, p1: p1, p2: p2, p3: p3)
            length += distance(from: lastPoint, to: point)
            lastPoint = point
        }
        
        return length
    }
    
    private func bezierPoints(from p0: CGPoint, to p3: CGPoint, control1 p1: CGPoint, control2: CGPoint) -> [CGPoint] {
        let steps = 20
        var points: [CGPoint] = []
        
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let point = bezierPoint(t: t, p0: p0, p1: p1, p2: p2, p3: p3)
            points.append(point)
        }
        
        return points
    }
    
    private func bezierPoint(t: CGFloat, p0: CGPoint, p1: CGPoint, p2: CGPoint, p3: CGPoint) -> CGPoint {
        let mt = 1 - t
        let mt2 = mt * mt
        let mt3 = mt2 * mt
        let t2 = t * t
        let t3 = t2 * t
        
        let x = mt3 * p0.x + 3 * mt2 * t * p1.x + 3 * mt * t2 * p2.x + t3 * p3.x
        let y = mt3 * p0.y + 3 * mt2 * t * p1.y + 3 * mt * t2 * p2.y + t3 * p3.y
        
        return CGPoint(x: x, y: y)
    }
    
    private func quadBezierLength(from p0: CGPoint, to p2: CGPoint, control p1: CGPoint) -> CGFloat {
        // Simple approximation by sampling points along the curve
        let steps = 20
        var length: CGFloat = 0
        var lastPoint = p0
        
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let point = quadBezierPoint(t: t, p0: p0, p1: p1, p2: p2)
            length += distance(from: lastPoint, to: point)
            lastPoint = point
        }
        
        return length
    }
    
    private func quadBezierPoints(from p0: CGPoint, to p2: CGPoint, control p1: CGPoint) -> [CGPoint] {
        let steps = 20
        var points: [CGPoint] = []
        
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let point = quadBezierPoint(t: t, p0: p0, p1: p1, p2: p2)
            points.append(point)
        }
        
        return points
    }
    
    private func quadBezierPoint(t: CGFloat, p0: CGPoint, p1: CGPoint, p2: CGPoint) -> CGPoint {
        let mt = 1 - t
        let mt2 = mt * mt
        let t2 = t * t
        
        let x = mt2 * p0.x + 2 * mt * t * p1.x + t2 * p2.x
        let y = mt2 * p0.y + 2 * mt * t * p1.y + t2 * p2.y
        
        return CGPoint(x: x, y: y)
    }
}

// MARK: - Extension for Font to get UIFont
extension Font {
    var uiFont: UIFont {
        switch self {
        case .largeTitle: return UIFont.preferredFont(forTextStyle: .largeTitle)
        case .title: return UIFont.preferredFont(forTextStyle: .title1)
        case .title2: return UIFont.preferredFont(forTextStyle: .title2)
        case .title3: return UIFont.preferredFont(forTextStyle: .title3)
        case .headline: return UIFont.preferredFont(forTextStyle: .headline)
        case .subheadline: return UIFont.preferredFont(forTextStyle: .subheadline)
        case .body: return UIFont.preferredFont(forTextStyle: .body)
        case .callout: return UIFont.preferredFont(forTextStyle: .callout)
        case .footnote: return UIFont.preferredFont(forTextStyle: .footnote)
        case .caption: return UIFont.preferredFont(forTextStyle: .caption1)
        case .caption2: return UIFont.preferredFont(forTextStyle: .caption2)
        default:
            // Try to get a system font with the same size as the current font
            let size = UIFont.preferredFont(forTextStyle: .body).pointSize
            return UIFont.systemFont(ofSize: size)
        }
    }
}

// MARK: - Extension for CGRect to get center point
extension CGRect {
    var center: CGPoint {
        return CGPoint(x: midX, y: midY)
    }
}

// MARK: - Preview

struct TextOnPathView_Previews: PreviewProvider {
    static var previews: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width, geometry.size.height) * 0.8
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            
            // Create a circular path
            let radius = width / 2
            let path = Path { path in
                path.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .degrees(-90),
                    endAngle: .degrees(270),
                    clockwise: false
                )
            }
            
            VStack {
                TextOnPathView(
                    text: "Text on a Circular Path • ",
                    font: .title3,
                    textColor: .white,
                    path: path,
                    isClosed: true,
                    spacing: 0,
                    isFlipped: false,
                    isUpsideDown: false,
                    tracking: 0
                )
                .frame(width: width, height: width)
                .background(Color.blue.opacity(0.2))
                .cornerRadius(10)
                .padding()
                
                // Example with a wavy path
                let wavePath = Path { path in
                    let amplitude: CGFloat = 20
                    let frequency: CGFloat = 0.02
                    let width = geometry.size.width - 40
                    
                    path.move(to: CGPoint(x: 20, y: 50))
                    
                    for x in stride(from: 20, through: width + 20, by: 1) {
                        let y = 50 + sin((x - 20) * frequency) * amplitude
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                
                TextOnPathView(
                    text: "Text on a Wavy Path",
                    font: .headline,
                    textColor: .white,
                    path: wavePath,
                    isClosed: false,
                    spacing: 0,
                    isFlipped: false,
                    isUpsideDown: false,
                    tracking: 0
                )
                .frame(height: 100)
                .background(Color.green.opacity(0.2))
                .cornerRadius(10)
                .padding()
            }
        }
    }
}
