import SwiftUI

/// Represents a motion path that can be used to animate views along a custom path
struct MotionPath: Identifiable, Codable {
    let id = UUID()
    var name: String
    var points: [CGPoint]
    var isClosed: Bool
    var timingCurve: TimingCurve = .easeInOut
    var autoOrient: Bool = true
    
    // Predefined motion paths
    static let line = MotionPath(
        name: "Straight Line",
        points: [
            CGPoint(x: 0, y: 0),
            CGPoint(x: 1, y: 1)
        ],
        isClosed: false
    )
    
    static let arc = MotionPath(
        name: "Arc",
        points: [
            CGPoint(x: 0, y: 1),
            CGPoint(x: 0.5, y: 0.2),
            CGPoint(x: 1, y: 1)
        ],
        isClosed: false,
        timingCurve: .easeInOut
    )
    
    static let circle = MotionPath(
        name: "Circle",
        points: [
            CGPoint(x: 0.5, y: 0),
            CGPoint(x: 1, y: 0.5),
            CGPoint(x: 0.5, y: 1),
            CGPoint(x: 0, y: 0.5),
            CGPoint(x: 0.5, y: 0)
        ],
        isClosed: true
    )
    
    static let figure8 = MotionPath(
        name: "Figure 8",
        points: [
            CGPoint(x: 0.5, y: 0.2),
            CGPoint(x: 0.8, y: 0.5),
            CGPoint(x: 0.5, y: 0.8),
            CGPoint(x: 0.2, y: 0.5),
            CGPoint(x: 0.5, y: 0.2)
        ],
        isClosed: true
    )
    
    static let wave = MotionPath(
        name: "Wave",
        points: [
            CGPoint(x: 0, y: 0.5),
            CGPoint(x: 0.25, y: 0.3),
            CGPoint(x: 0.5, y: 0.7),
            CGPoint(x: 0.75, y: 0.3),
            CGPoint(x: 1, y: 0.5)
        ],
        isClosed: false,
        timingCurve: .sine
    )
    
    static let allPresets: [MotionPath] = [.line, .arc, .circle, .figure8, .wave]
    
    /// Returns a point along the path at the given progress (0-1)
    func point(at progress: CGFloat) -> CGPoint {
        guard !points.isEmpty else { return .zero }
        guard points.count > 1 else { return points[0] }
        
        let totalPoints = points.count
        let totalSegments = isClosed ? totalPoints : totalPoints - 1
        
        // Calculate which segment we're in
        let segmentProgress = progress * CGFloat(totalSegments)
        let segmentIndex = min(Int(segmentProgress), totalSegments - 1)
        let segmentT = segmentProgress - CGFloat(segmentIndex)
        
        let startPoint = points[segmentIndex]
        let endPoint = points[(segmentIndex + 1) % totalPoints]
        
        // Apply timing curve to t
        let t = timingCurve.value(for: segmentT)
        
        // Linear interpolation between points
        return CGPoint(
            x: startPoint.x + (endPoint.x - startPoint.x) * t,
            y: startPoint.y + (endPoint.y - startPoint.y) * t
        )
    }
    
    /// Returns the angle (in radians) of the path at the given progress (0-1)
    func angle(at progress: CGFloat) -> Angle {
        guard points.count > 1 else { return .zero }
        
        let epsilon: CGFloat = 0.01
        let p1 = point(at: max(0, progress - epsilon))
        let p2 = point(at: min(1, progress + epsilon))
        
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        
        return .radians(Double(atan2(dy, dx)))
    }
    
    /// Creates a SwiftUI path from the motion path
    func path(in rect: CGRect) -> Path {
        guard !points.isEmpty else { return Path() }
        
        return Path { path in
            let startPoint = CGPoint(
                x: points[0].x * rect.width,
                y: points[0].y * rect.height
            )
            
            path.move(to: startPoint)
            
            if points.count > 1 {
                for i in 1..<points.count {
                    let point = CGPoint(
                        x: points[i].x * rect.width,
                        y: points[i].y * rect.height
                    )
                    path.addLine(to: point)
                }
                
                if isClosed {
                    path.closeSubpath()
                }
            }
        }
    }
}

/// Defines timing curves for motion paths
enum TimingCurve: String, Codable, CaseIterable {
    case linear
    case easeIn
    case easeOut
    case easeInOut
    case sine
    case bounce
    
    func value(for t: CGFloat) -> CGFloat {
        switch self {
        case .linear:
            return t
        case .easeIn:
            return t * t
        case .easeOut:
            return t * (2 - t)
        case .easeInOut:
            return t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t
        case .sine:
            return sin(t * .pi / 2)
        case .bounce:
            return bounceEaseOut(t: t)
        }
    }
    
    private func bounceEaseOut(t: CGFloat) -> CGFloat {
        if t < 4/11.0 {
            return (121 * t * t) / 16.0
        } else if t < 8/11.0 {
            return (363/40.0 * t * t) - (99/10.0 * t) + 17/5.0
        } else if t < 9/10.0 {
            return (4356/361.0 * t * t) - (35442/1805.0 * t) + 16061/1805.0
        }
        return (54/5.0 * t * t) - (513/25.0 * t) + 268/25.0
    }
    
    var displayName: String {
        rawValue.prefix(1).capitalized + rawValue.dropFirst()
    }
}
