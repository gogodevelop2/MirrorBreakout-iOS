import Foundation
import CoreGraphics
import SwiftUI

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

// Game object extensions for consistent CGRect creation
extension Ball {
    var rect: CGRect {
        CGRect(x: position.x - radius, y: position.y - radius, width: radius * 2, height: radius * 2)
    }
}

// Physics utilities for common collision calculations
struct PhysicsUtils {
    // Find closest point on rectangle to a given point
    static func closestPoint(on rect: CGRect, to point: CGPoint) -> CGPoint {
        let closestX = max(rect.minX, min(point.x, rect.maxX))
        let closestY = max(rect.minY, min(point.y, rect.maxY))
        return CGPoint(x: closestX, y: closestY)
    }
    
    // Calculate collision normal from collision point to ball center
    static func collisionNormal(from collisionPoint: CGPoint, to ballCenter: CGPoint) -> CGPoint {
        let deltaX = ballCenter.x - collisionPoint.x
        let deltaY = ballCenter.y - collisionPoint.y
        let distance = sqrt(deltaX * deltaX + deltaY * deltaY)
        
        if distance > 0.001 {
            return CGPoint(x: deltaX / distance, y: deltaY / distance)
        } else {
            return CGPoint(x: 1, y: 0) // Default normal
        }
    }
    
    // Calculate reflection using normal vector
    static func reflect(velocity: CGPoint, normal: CGPoint) -> CGPoint {
        let dotProduct = velocity.x * normal.x + velocity.y * normal.y
        return CGPoint(
            x: velocity.x - 2 * dotProduct * normal.x,
            y: velocity.y - 2 * dotProduct * normal.y
        )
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

// Rendering utilities for consistent drawing
struct RenderUtils {
    // Draw a rounded rectangle with consistent styling
    static func drawRoundedRect(
        context: GraphicsContext,
        rect: CGRect,
        color: Color,
        cornerRadius: CGFloat
    ) {
        context.fill(
            Path(roundedRect: rect, cornerRadius: cornerRadius),
            with: .color(color)
        )
    }
    
    // Draw a circle with consistent styling
    static func drawCircle(
        context: GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        let rect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        context.fill(
            Path(ellipseIn: rect),
            with: .color(color)
        )
    }
}