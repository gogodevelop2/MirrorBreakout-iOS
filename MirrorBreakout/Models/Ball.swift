import SwiftUI
import Foundation

struct Ball {
    var position: CGPoint
    var velocity: CGPoint
    var radius: CGFloat
    
    init() {
        self.radius = GameConfig.Ball.radius
        self.position = CGPoint(
            x: GameConfig.centerX(),
            y: GameConfig.centerY()
        )
        
        // Initial velocity - will be set by createInitialBalls()
        let angle = Double.random(in: -Double.pi/4...Double.pi/4)
        let speed = GameConfig.Ball.initialSpeed
        self.velocity = CGPoint(
            x: CGFloat(cos(angle)) * speed,
            y: -CGFloat(sin(angle)) * speed
        )
    }
    
    mutating func update(deltaTime: Double) {
        // 이전 위치 저장 (연속 충돌 감지용)
        let oldPosition = position
        
        // Update position based on velocity
        position.x += velocity.x * CGFloat(deltaTime)
        position.y += velocity.y * CGFloat(deltaTime)
        
        // Bounce off walls
        bounceOffWalls()
        
        // Apply physics constraints
        PhysicsEngine.limitBallSpeed(&velocity)
    }
    
    mutating func reset() {
        position = CGPoint(
            x: GameConfig.centerX(),
            y: GameConfig.centerY()
        )
        
        // Random initial direction
        let angle = Double.random(in: -Double.pi/4...Double.pi/4)
        let speed = GameConfig.Ball.initialSpeed
        velocity = CGPoint(
            x: CGFloat(cos(angle)) * speed,  // cos for x component
            y: -CGFloat(sin(angle)) * speed  // -sin for upward movement
        )
    }
    
    mutating func bounceOffWalls() {
        let _ = PhysicsEngine.constrainToScreen(position: &position, velocity: &velocity, radius: radius)
    }
    
    mutating func bounceOffPaddle(paddle: Paddle) {
        let result = PhysicsEngine.calculatePaddleReflectionRealistic(
            ballPosition: position,
            ballVelocity: velocity,
            ballRadius: radius,
            paddle: paddle,
            paddleMomentum: paddle.momentum // 웹버전 모멘텀 전달
        )
        
        if result.collisionPoint != nil {
            velocity = result.newVelocity
            
            // Position ball outside paddle to prevent sticking
            let paddleRect = CGRect(x: paddle.left, y: paddle.top, width: paddle.width, height: paddle.height)
            
            if paddle.isPlayer {
                // Player paddle: position ball above
                position.y = paddleRect.minY - radius - 2 // 더 멀리 배치
            } else {
                // AI paddle: position ball below
                position.y = paddleRect.maxY + radius + 2 // 더 멀리 배치
            }
        }
    }
    
    mutating func bounceOffBrick(brick: Brick) {
        let result = PhysicsEngine.calculateBrickReflection(
            ballPosition: position,
            ballVelocity: velocity,
            ballRadius: radius,
            brick: brick
        )
        
        if result.collisionPoint != nil {
            velocity = result.newVelocity
            
            // Position ball outside brick using collision normal
            let deltaX = position.x - result.collisionPoint!.x
            let deltaY = position.y - result.collisionPoint!.y
            let distance = sqrt(deltaX * deltaX + deltaY * deltaY)
            
            if distance > 0.001 {
                let normalX = deltaX / distance
                let normalY = deltaY / distance
                
                // Move ball to just outside the brick
                let separationDistance = radius + 1 // 1 pixel buffer
                position.x = result.collisionPoint!.x + normalX * separationDistance
                position.y = result.collisionPoint!.y + normalY * separationDistance
            }
        }
    }
    
    // This method is now replaced by PhysicsEngine.limitBallSpeed()
    
    // Proper collision detection using physics engine with continuous detection
    func intersects(with paddle: Paddle, oldPosition: CGPoint? = nil) -> Bool {
        let paddleRect = CGRect(x: paddle.left, y: paddle.top, width: paddle.width, height: paddle.height)
        
        // 기본 충돌 검사
        let basicCollision = PhysicsEngine.ballIntersectsRect(
            ballPosition: position,
            ballRadius: radius,
            rect: paddleRect
        )
        
        // 연속 충돌 검사 (빠른 움직임에서 관통 방지)
        if let old = oldPosition, !basicCollision {
            let continuousCollision = PhysicsEngine.continuousCollisionCheck(
                oldPosition: old,
                newPosition: position,
                ballRadius: radius,
                rect: paddleRect
            )
            return continuousCollision != nil
        }
        
        return basicCollision
    }
    
    func intersects(with brick: Brick) -> Bool {
        let brickRect = CGRect(x: brick.left, y: brick.top, width: brick.width, height: brick.height)
        return PhysicsEngine.ballIntersectsRect(
            ballPosition: position,
            ballRadius: radius,
            rect: brickRect
        )
    }
}