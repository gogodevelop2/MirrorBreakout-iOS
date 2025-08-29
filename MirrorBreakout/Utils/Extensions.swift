import Foundation
import CoreGraphics

// Useful extensions for Mirror Breakout

extension CGPoint {
    // Calculate distance to another point
    func distance(to point: CGPoint) -> CGFloat {
        return sqrt(pow(x - point.x, 2) + pow(y - point.y, 2))
    }
    
    // Create point with angle and distance
    init(angle: Double, distance: CGFloat) {
        self.init(
            x: CGFloat(cos(angle)) * distance,
            y: CGFloat(sin(angle)) * distance
        )
    }
    
    // Add two points
    static func + (left: CGPoint, right: CGPoint) -> CGPoint {
        return CGPoint(x: left.x + right.x, y: left.y + right.y)
    }
    
    // Subtract two points
    static func - (left: CGPoint, right: CGPoint) -> CGPoint {
        return CGPoint(x: left.x - right.x, y: left.y - right.y)
    }
    
    // Multiply point by scalar
    static func * (point: CGPoint, scalar: CGFloat) -> CGPoint {
        return CGPoint(x: point.x * scalar, y: point.y * scalar)
    }
}

extension CGFloat {
    // Convert degrees to radians
    var toRadians: CGFloat {
        return self * .pi / 180
    }
    
    // Convert radians to degrees
    var toDegrees: CGFloat {
        return self * 180 / .pi
    }
    
    // Clamp value between min and max
    func clamped(min: CGFloat, max: CGFloat) -> CGFloat {
        return Swift.max(min, Swift.min(max, self))
    }
}

extension Double {
    // Convert degrees to radians
    var toRadians: Double {
        return self * .pi / 180
    }
    
    // Convert radians to degrees
    var toDegrees: Double {
        return self * 180 / .pi
    }
    
    // Clamp value between min and max
    func clamped(min: Double, max: Double) -> Double {
        return Swift.max(min, Swift.min(max, self))
    }
}

// Math utilities
struct MathUtils {
    // Linear interpolation
    static func lerp(from: CGFloat, to: CGFloat, t: CGFloat) -> CGFloat {
        return from + (to - from) * t
    }
    
    // Normalize value from one range to another
    static func normalize(value: CGFloat, fromMin: CGFloat, fromMax: CGFloat, toMin: CGFloat, toMax: CGFloat) -> CGFloat {
        let normalized = (value - fromMin) / (fromMax - fromMin)
        return toMin + normalized * (toMax - toMin)
    }
    
    // Random CGFloat between min and max
    static func randomFloat(min: CGFloat, max: CGFloat) -> CGFloat {
        return min + CGFloat.random(in: 0...1) * (max - min)
    }
    
    // Random angle in radians
    static func randomAngle() -> Double {
        return Double.random(in: 0...(2 * .pi))
    }
}