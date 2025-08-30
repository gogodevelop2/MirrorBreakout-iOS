import SwiftUI
import Foundation

class CollisionManager: ObservableObject {
    
    // MARK: - Main Collision Processing
    func processCollisions(
        balls: inout [Ball],
        playerPaddle: Paddle,
        aiPaddle: Paddle,
        playerBricks: inout [Brick],
        aiBricks: inout [Brick]
    ) -> [GameEvent] {
        var events: [GameEvent] = []
        
        for i in 0..<balls.count {
            // Ball vs Player Paddle
            if detectBallPaddleCollision(ball: balls[i], paddle: playerPaddle) {
                balls[i] = applyPaddleCollision(ball: balls[i], paddle: playerPaddle)
                events.append(.paddleHit(isPlayerPaddle: true))
            }
            
            // Ball vs AI Paddle
            if detectBallPaddleCollision(ball: balls[i], paddle: aiPaddle) {
                balls[i] = applyPaddleCollision(ball: balls[i], paddle: aiPaddle)
                events.append(.paddleHit(isPlayerPaddle: false))
            }
            
            // Ball vs Player Bricks
            if let brickIndex = findCollidingBrick(ball: balls[i], bricks: playerBricks) {
                let brick = playerBricks[brickIndex]
                balls[i] = applyBrickCollision(ball: balls[i], brick: brick)
                playerBricks.remove(at: brickIndex)
                events.append(.brickDestroyed(isPlayerBrick: true, points: GameConfig.Game.pointsPerBrick))
            }
            
            // Ball vs AI Bricks
            if let brickIndex = findCollidingBrick(ball: balls[i], bricks: aiBricks) {
                let brick = aiBricks[brickIndex]
                balls[i] = applyBrickCollision(ball: balls[i], brick: brick)
                aiBricks.remove(at: brickIndex)
                events.append(.brickDestroyed(isPlayerBrick: false, points: GameConfig.Game.pointsPerBrick))
            }
            
            // Ball vs Walls (handled in updateBall)
            balls[i] = applyWallCollision(ball: balls[i])
        }
        
        return events
    }
    
    // MARK: - Ball Updates
    func updateBall(_ ball: inout Ball, deltaTime: Double) {
        ball.updatePosition(deltaTime: deltaTime)
        ball = applyWallCollision(ball: ball)
        ball.velocity = PhysicsEngine.limitBallSpeed(ball.velocity)
    }
    
    // MARK: - Collision Detection
    private func detectBallPaddleCollision(ball: Ball, paddle: Paddle) -> Bool {
        return PhysicsEngine.ballIntersectsRect(
            ballPosition: ball.position,
            ballRadius: ball.radius,
            rect: paddle.rect
        )
    }
    
    private func findCollidingBrick(ball: Ball, bricks: [Brick]) -> Int? {
        return bricks.firstIndex { brick in
            PhysicsEngine.ballIntersectsRect(
                ballPosition: ball.position,
                ballRadius: ball.radius,
                rect: brick.rect
            )
        }
    }
    
    // MARK: - Collision Responses
    private func applyPaddleCollision(ball: Ball, paddle: Paddle) -> Ball {
        var updatedBall = ball
        
        let result = PhysicsEngine.calculatePaddleReflectionRealistic(
            ballPosition: ball.position,
            ballVelocity: ball.velocity,
            ballRadius: ball.radius,
            paddle: paddle,
            paddleMomentum: paddle.momentum
        )
        
        if result.collisionPoint != nil {
            updatedBall.velocity = result.newVelocity
            
            // Position ball outside paddle to prevent sticking
            if paddle.isPlayer {
                // Player paddle: position ball above
                updatedBall.position.y = paddle.rect.minY - ball.radius - 2
            } else {
                // AI paddle: position ball below
                updatedBall.position.y = paddle.rect.maxY + ball.radius + 2
            }
        }
        
        return updatedBall
    }
    
    private func applyBrickCollision(ball: Ball, brick: Brick) -> Ball {
        var updatedBall = ball
        
        let result = PhysicsEngine.calculateBrickReflection(
            ballPosition: ball.position,
            ballVelocity: ball.velocity,
            ballRadius: ball.radius,
            brick: brick
        )
        
        if let collisionPoint = result.collisionPoint {
            updatedBall.velocity = result.newVelocity
            
            // Position ball outside brick using collision normal
            let deltaX = ball.position.x - collisionPoint.x
            let deltaY = ball.position.y - collisionPoint.y
            let distance = sqrt(deltaX * deltaX + deltaY * deltaY)
            
            if distance > 0.001 {
                let normalX = deltaX / distance
                let normalY = deltaY / distance
                
                // Move ball to just outside the brick
                let separationDistance = ball.radius + 1
                updatedBall.position.x = collisionPoint.x + normalX * separationDistance
                updatedBall.position.y = collisionPoint.y + normalY * separationDistance
            }
        }
        
        return updatedBall
    }
    
    private func applyWallCollision(ball: Ball) -> Ball {
        var updatedBall = ball
        let _ = PhysicsEngine.constrainToScreen(
            position: &updatedBall.position,
            velocity: &updatedBall.velocity,
            radius: ball.radius
        )
        return updatedBall
    }
}