import SwiftUI
import Foundation

class AIManager: ObservableObject {
    private var targetX: CGFloat = 0
    private var velocity: CGFloat = 0
    private var difficulty: AIDifficulty = .medium
    
    func updateAIPaddle(_ paddle: inout Paddle, balls: [Ball], deltaTime: Double) {
        guard !paddle.isPlayer else { return }
        
        // Find closest ball to AI paddle
        guard let closestBall = getClosestBall(to: paddle, from: balls) else { return }
        
        // Simple AI: follow ball X position
        targetX = closestBall.position.x
        
        // Smooth movement towards target
        let distance = targetX - paddle.center.x
        let maxSpeed = GameConfig.Paddle.maxSpeed
        
        if abs(distance) > 1 {
            let direction: CGFloat = distance > 0 ? 1 : -1
            velocity = direction * maxSpeed * difficulty.speed
        } else {
            velocity = 0
        }
        
        // Update paddle position
        let newX = paddle.center.x + velocity * CGFloat(deltaTime)
        paddle.moveTo(x: newX)
    }
    
    func setDifficulty(_ difficulty: AIDifficulty) {
        self.difficulty = difficulty
    }
    
    private func getClosestBall(to paddle: Paddle, from balls: [Ball]) -> Ball? {
        guard !balls.isEmpty else { return nil }
        
        return balls.min { ball1, ball2 in
            let dist1 = abs(ball1.position.x - paddle.center.x)
            let dist2 = abs(ball2.position.x - paddle.center.x)
            return dist1 < dist2
        }
    }
    
    // Advanced AI features for future use
    func predictBallPath(ball: Ball) -> CGPoint {
        // Simple prediction: where will the ball be in 1 second
        return CGPoint(
            x: ball.position.x + ball.velocity.x,
            y: ball.position.y + ball.velocity.y
        )
    }
    
    func calculateOptimalPosition(for ball: Ball, paddle: Paddle) -> CGFloat {
        // For now, just return ball's X position
        // Future: consider ball velocity and trajectory
        return ball.position.x
    }
}