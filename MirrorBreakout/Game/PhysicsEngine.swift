import Foundation
import CoreGraphics

// Simple physics engine for Mirror Breakout
class PhysicsEngine {
    
    // Calculate reflection angle for ball collision with paddle
    static func calculatePaddleReflection(
        ballPosition: CGPoint,
        ballVelocity: CGPoint,
        paddle: Paddle
    ) -> CGPoint {
        // Distance from paddle center (-1 to 1)
        let relativeX = (ballPosition.x - paddle.center.x) / (paddle.width / 2)
        
        // Clamp to prevent extreme angles
        let clampedX = max(-0.8, min(0.8, relativeX))
        
        // Calculate new angle (max ±60 degrees)
        let bounceAngle = Double(clampedX) * Double.pi / 3
        
        let currentSpeed = sqrt(Double(ballVelocity.x * ballVelocity.x + ballVelocity.y * ballVelocity.y))
        
        // Ensure minimum speed
        let speed = max(Double(GameConfig.Ball.minSpeed), currentSpeed)
        
        let newVelocityX = CGFloat(sin(bounceAngle)) * CGFloat(speed)
        let newVelocityY: CGFloat
        
        if paddle.isPlayer {
            // Player paddle: ball goes upward
            newVelocityY = -CGFloat(abs(cos(bounceAngle))) * CGFloat(speed)
        } else {
            // AI paddle: ball goes downward  
            newVelocityY = CGFloat(abs(cos(bounceAngle))) * CGFloat(speed)
        }
        
        return CGPoint(x: newVelocityX, y: newVelocityY)
    }
    
    // Calculate reflection for brick collision using proper circle-rectangle collision
    static func calculateBrickReflection(
        ballPosition: CGPoint,
        ballVelocity: CGPoint,
        ballRadius: CGFloat,
        brick: Brick
    ) -> (newVelocity: CGPoint, collisionPoint: CGPoint?) {
        let brickRect = CGRect(x: brick.left, y: brick.top, width: brick.width, height: brick.height)
        
        // Find closest point on rectangle to circle center
        let closestX = max(brickRect.minX, min(ballPosition.x, brickRect.maxX))
        let closestY = max(brickRect.minY, min(ballPosition.y, brickRect.maxY))
        let closestPoint = CGPoint(x: closestX, y: closestY)
        
        // Calculate distance from ball center to closest point
        let deltaX = ballPosition.x - closestX
        let deltaY = ballPosition.y - closestY
        let distanceSquared = deltaX * deltaX + deltaY * deltaY
        
        // No collision if distance is greater than radius
        if distanceSquared > ballRadius * ballRadius {
            return (ballVelocity, nil)
        }
        
        let distance = sqrt(distanceSquared)
        
        // Calculate collision normal (direction from collision point to ball center)
        var normalX: CGFloat = 0
        var normalY: CGFloat = 0
        
        if distance > 0.001 { // Avoid division by zero
            normalX = deltaX / distance
            normalY = deltaY / distance
        } else {
            // Ball is exactly on the edge, use velocity direction
            let velMagnitude = sqrt(ballVelocity.x * ballVelocity.x + ballVelocity.y * ballVelocity.y)
            if velMagnitude > 0 {
                normalX = -ballVelocity.x / velMagnitude
                normalY = -ballVelocity.y / velMagnitude
            } else {
                normalX = 1 // Default normal
                normalY = 0
            }
        }
        
        // Reflect velocity using: v' = v - 2(v·n)n
        let dotProduct = ballVelocity.x * normalX + ballVelocity.y * normalY
        let reflectedVelocity = CGPoint(
            x: ballVelocity.x - 2 * dotProduct * normalX,
            y: ballVelocity.y - 2 * dotProduct * normalY
        )
        
        return (reflectedVelocity, closestPoint)
    }
    
    // Ensure ball stays within screen bounds with proper collision
    static func constrainToScreen(position: inout CGPoint, velocity: inout CGPoint, radius: CGFloat) -> Bool {
        var collisionOccurred = false
        
        // Left wall
        if position.x - radius <= 0 {
            position.x = radius
            if velocity.x < 0 {
                velocity.x = -velocity.x // 완전한 탄성 충돌
                collisionOccurred = true
            }
        }
        
        // Right wall
        if position.x + radius >= GameConfig.screenWidth {
            position.x = GameConfig.screenWidth - radius
            if velocity.x > 0 {
                velocity.x = -velocity.x // 완전한 탄성 충돌
                collisionOccurred = true
            }
        }
        
        // Top wall
        if position.y - radius <= 0 {
            position.y = radius
            if velocity.y < 0 {
                velocity.y = -velocity.y // 완전한 탄성 충돌
                collisionOccurred = true
            }
        }
        
        // Bottom wall
        if position.y + radius >= GameConfig.screenHeight {
            position.y = GameConfig.screenHeight - radius
            if velocity.y > 0 {
                velocity.y = -velocity.y // 완전한 탄성 충돌
                collisionOccurred = true
            }
        }
        
        return collisionOccurred
    }
    
    // 웹버전 각도 보정 시스템 - 너무 수평/수직으로 가는 것 방지
    static func correctAngleIfNeeded(velocity: CGPoint, minAngleRatio: CGFloat) -> CGPoint {
        let absX = abs(velocity.x)
        let absY = abs(velocity.y)
        let ratio = min(absX, absY) / max(absX, absY)
        
        // 각도가 너무 얕으면 (웹버전과 동일한 임계값)
        if ratio < minAngleRatio {
            let speed = sqrt(Double(velocity.x * velocity.x + velocity.y * velocity.y))
            
            if absX < absY {
                // 너무 수직 -> 수평 성분 추가
                let sign: CGFloat = velocity.x >= 0 ? 1 : -1
                let newX = sign * CGFloat(speed) * 0.3 // 30% 수평
                let newY = (velocity.y >= 0 ? 1 : -1) * CGFloat(speed) * 0.95 // 95% 수직
                return CGPoint(x: newX, y: newY)
            } else {
                // 너무 수평 -> 수직 성분 추가
                let sign: CGFloat = velocity.y >= 0 ? 1 : -1
                let newX = (velocity.x >= 0 ? 1 : -1) * CGFloat(speed) * 0.95 // 95% 수평
                let newY = sign * CGFloat(speed) * 0.3 // 30% 수직
                return CGPoint(x: newX, y: newY)
            }
        }
        
        return velocity
    }
    
    // Proper circle-rectangle collision detection
    static func ballIntersectsRect(
        ballPosition: CGPoint,
        ballRadius: CGFloat,
        rect: CGRect
    ) -> Bool {
        // Find closest point on rectangle to circle center
        let closestX = max(rect.minX, min(ballPosition.x, rect.maxX))
        let closestY = max(rect.minY, min(ballPosition.y, rect.maxY))
        
        // Calculate distance from ball center to closest point
        let deltaX = ballPosition.x - closestX
        let deltaY = ballPosition.y - closestY
        let distanceSquared = deltaX * deltaX + deltaY * deltaY
        
        return distanceSquared <= ballRadius * ballRadius
    }
    
    // 연속 충돌 감지 - 빠른 움직임에서 관통 방지
    static func continuousCollisionCheck(
        oldPosition: CGPoint,
        newPosition: CGPoint,
        ballRadius: CGFloat,
        rect: CGRect
    ) -> CGPoint? {
        // 선분과 사각형의 교차점 찾기 (simplified)
        let trajectory = CGPoint(x: newPosition.x - oldPosition.x, y: newPosition.y - oldPosition.y)
        let distance = sqrt(trajectory.x * trajectory.x + trajectory.y * trajectory.y)
        
        if distance < 0.001 { return nil }
        
        // 궤적을 여러 단계로 나누어 검사
        let steps = max(1, Int(distance / ballRadius))
        
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let testPos = CGPoint(
                x: oldPosition.x + trajectory.x * t,
                y: oldPosition.y + trajectory.y * t
            )
            
            if ballIntersectsRect(ballPosition: testPos, ballRadius: ballRadius, rect: rect) {
                return testPos
            }
        }
        
        return nil
    }
    
    // Calculate paddle reflection with realistic physics (웹버전 참조)
    static func calculatePaddleReflectionRealistic(
        ballPosition: CGPoint,
        ballVelocity: CGPoint,
        ballRadius: CGFloat,
        paddle: Paddle,
        paddleMomentum: CGFloat = 0
    ) -> (newVelocity: CGPoint, collisionPoint: CGPoint?) {
        let paddleRect = CGRect(x: paddle.left, y: paddle.top, width: paddle.width, height: paddle.height)
        
        // Check if collision actually occurred
        if !ballIntersectsRect(ballPosition: ballPosition, ballRadius: ballRadius, rect: paddleRect) {
            return (ballVelocity, nil)
        }
        
        // Find closest point on paddle to ball
        let closestX = max(paddleRect.minX, min(ballPosition.x, paddleRect.maxX))
        let closestY = max(paddleRect.minY, min(ballPosition.y, paddleRect.maxY))
        let closestPoint = CGPoint(x: closestX, y: closestY)
        
        // Calculate collision normal
        let deltaX = ballPosition.x - closestX
        let deltaY = ballPosition.y - closestY
        let distance = sqrt(deltaX * deltaX + deltaY * deltaY)
        
        var normalX: CGFloat = 0
        var normalY: CGFloat = 0
        
        if distance > 0.001 {
            normalX = deltaX / distance
            normalY = deltaY / distance
        } else {
            // Default to vertical normal based on paddle type
            normalX = 0
            normalY = paddle.isPlayer ? -1 : 1
        }
        
        // Add spin based on where ball hit paddle (left/right of center)
        let paddleCenterX = paddle.center.x
        let hitOffset = (ballPosition.x - paddleCenterX) / (paddle.width / 2)
        let clampedOffset = max(-0.8, min(0.8, hitOffset)) // Limit extreme angles
        
        // Calculate base reflection
        let dotProduct = ballVelocity.x * normalX + ballVelocity.y * normalY
        var reflectedX = ballVelocity.x - 2 * dotProduct * normalX
        var reflectedY = ballVelocity.y - 2 * dotProduct * normalY
        
        // 웹버전 패들 모멘텀 전달 시스템
        let currentSpeed = sqrt(reflectedX * reflectedX + reflectedY * reflectedY)
        
        // 패들 모멘텀 추가 (웹버전과 동일한 로직)
        if currentSpeed < Double(GameConfig.Ball.maxSpeed) * 0.9 {
            reflectedX += paddleMomentum * 0.2 // MOMENTUM_TRANSFER = 0.2
        }
        
        // Add horizontal component based on hit position
        let speed = sqrt(reflectedX * reflectedX + reflectedY * reflectedY)
        let spinInfluence: CGFloat = 0.3 // How much the hit position affects direction
        
        reflectedX += clampedOffset * speed * spinInfluence
        
        // 웹버전 최소 수직 속도 보장 (더 강화됨)
        let minVerticalSpeed: CGFloat = max(speed * 0.4, 200) // 최소 200px/s
        if paddle.isPlayer {
            reflectedY = min(reflectedY, -minVerticalSpeed) // Ensure upward for player
        } else {
            reflectedY = max(reflectedY, minVerticalSpeed)  // Ensure downward for AI
        }
        
        // 각도 보정 시스템 (웹버전 참조)
        let finalVelocity = correctAngleIfNeeded(
            velocity: CGPoint(x: reflectedX, y: reflectedY),
            minAngleRatio: 0.15 // ~8.5도 최소 각도
        )
        
        return (finalVelocity, closestPoint)
    }
    
    // Apply speed limits to ball velocity - 항상 최소 속도 보장
    static func limitBallSpeed(_ velocity: inout CGPoint) {
        let currentSpeed = sqrt(Double(velocity.x * velocity.x + velocity.y * velocity.y))
        
        if currentSpeed > Double(GameConfig.Ball.maxSpeed) {
            // 최대 속도 제한
            let scale = Double(GameConfig.Ball.maxSpeed) / currentSpeed
            velocity.x *= CGFloat(scale)
            velocity.y *= CGFloat(scale)
        } else if currentSpeed < Double(GameConfig.Ball.minSpeed) {
            // 최소 속도 강제 적용 (currentSpeed > 0 조건 제거)
            if currentSpeed > 0.001 { // 완전히 정지한 경우가 아니면
                let scale = Double(GameConfig.Ball.minSpeed) / currentSpeed
                velocity.x *= CGFloat(scale)
                velocity.y *= CGFloat(scale)
            } else {
                // 완전히 정지한 경우 임의의 방향으로 최소 속도 부여
                let randomAngle = Double.random(in: 0...(2 * .pi))
                velocity.x = CGFloat(cos(randomAngle)) * CGFloat(GameConfig.Ball.minSpeed)
                velocity.y = CGFloat(sin(randomAngle)) * CGFloat(GameConfig.Ball.minSpeed)
            }
        }
    }
}