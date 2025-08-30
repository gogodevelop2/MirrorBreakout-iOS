import SwiftUI
import Foundation

struct Ball: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGPoint
    let radius: CGFloat
    
    init(position: CGPoint = .zero, velocity: CGPoint = .zero, radius: CGFloat = GameConfig.Ball.radius) {
        self.position = position
        self.velocity = velocity
        self.radius = radius
    }
    
    mutating func updatePosition(deltaTime: Double) {
        position.x += velocity.x * CGFloat(deltaTime)
        position.y += velocity.y * CGFloat(deltaTime)
    }
    
    var bounds: CGRect {
        CGRect(
            x: position.x - radius,
            y: position.y - radius,
            width: radius * 2,
            height: radius * 2
        )
    }
    
    func isOutOfBounds(screenHeight: CGFloat, margin: CGFloat = 100) -> Bool {
        position.y < -margin || position.y > screenHeight + margin
    }
}