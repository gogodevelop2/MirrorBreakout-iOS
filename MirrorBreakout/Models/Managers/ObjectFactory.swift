import SwiftUI
import Foundation

struct ObjectFactory {
    
    // MARK: - Ball Creation
    static func createInitialBalls() -> [Ball] {
        var balls: [Ball] = []
        
        let centerX = GameConfig.centerX()
        let centerY = GameConfig.centerY()
        
        print("Creating balls - Screen: \(GameConfig.screenWidth) x \(GameConfig.screenHeight)")
        print("Center: (\(centerX), \(centerY))")
        
        // Ball 1: Player area - 중앙에서 좌측으로 대칭
        let playerPaddleY = GameConfig.Paddle.playerY()
        let playerBallPosition = CGPoint(
            x: centerX - 30,  // 중앙에서 왼쪽으로 30px
            y: playerPaddleY - 40  // 플레이어 패들 위쪽
        )
        
        let playerAngle = -Double.pi/6  // -30 degrees (upward left)
        let speed = GameConfig.Ball.initialSpeed
        var playerBallVelocity = CGPoint(
            x: CGFloat(sin(playerAngle)) * speed,   
            y: CGFloat(cos(playerAngle)) * speed    
        )
        if playerBallVelocity.y > 0 {
            playerBallVelocity.y = -playerBallVelocity.y // 확실히 위로
        }
        
        let playerBall = Ball(position: playerBallPosition, velocity: playerBallVelocity)
        balls.append(playerBall)
        
        // Ball 2: AI area - 중앙에서 우측으로 대칭
        let aiPaddleY = GameConfig.Paddle.aiY()
        let aiBallPosition = CGPoint(
            x: centerX + 30,  // 중앙에서 오른쪽으로 30px (대칭)
            y: aiPaddleY + 40  // AI 패들 아래쪽
        )
        
        let aiAngle = Double.pi/6  // 30 degrees (downward right)
        var aiBallVelocity = CGPoint(
            x: CGFloat(sin(aiAngle)) * speed,   
            y: CGFloat(cos(aiAngle)) * speed    
        )
        if aiBallVelocity.y < 0 {
            aiBallVelocity.y = -aiBallVelocity.y // 확실히 아래로
        }
        
        let aiBall = Ball(position: aiBallPosition, velocity: aiBallVelocity)
        balls.append(aiBall)
        
        print("Player ball: (\(playerBall.position.x), \(playerBall.position.y))")
        print("AI ball: (\(aiBall.position.x), \(aiBall.position.y))")
        print("Symmetry check: \(centerX - playerBall.position.x) vs \(aiBall.position.x - centerX)")
        
        return balls
    }
    
    static func createRandomBall(position: CGPoint) -> Ball {
        let angle = Double.random(in: -Double.pi/4...Double.pi/4)
        let speed = GameConfig.Ball.initialSpeed
        let velocity = CGPoint(
            x: CGFloat(cos(angle)) * speed,
            y: -CGFloat(sin(angle)) * speed
        )
        return Ball(position: position, velocity: velocity)
    }
    
    // MARK: - Paddle Creation
    static func createPlayerPaddle() -> Paddle {
        let centerX = GameConfig.centerX()
        let y = GameConfig.Paddle.playerY()
        let center = CGPoint(x: centerX, y: y)
        return Paddle(isPlayer: true, center: center)
    }
    
    static func createAIPaddle() -> Paddle {
        let centerX = GameConfig.centerX()
        let y = GameConfig.Paddle.aiY()
        let center = CGPoint(x: centerX, y: y)
        return Paddle(isPlayer: false, center: center)
    }
    
    // MARK: - Brick Creation
    static func createBricks() -> (playerBricks: [Brick], aiBricks: [Brick]) {
        var playerBricks: [Brick] = []
        var aiBricks: [Brick] = []
        
        let startX = GameConfig.brickGridStartX()
        
        // Create player bricks (from top edge)
        for row in 0..<GameConfig.Brick.rows {
            for col in 0..<GameConfig.Brick.cols {
                let x = startX + CGFloat(col) * (GameConfig.Brick.width + GameConfig.Brick.gapX)
                let y = GameConfig.Brick.playerStartY + CGFloat(row) * (GameConfig.Brick.height + GameConfig.Brick.gapY)
                
                let brick = Brick(
                    position: CGPoint(x: x, y: y),
                    isPlayerBrick: true
                )
                playerBricks.append(brick)
            }
        }
        
        // Create AI bricks (from bottom edge)
        let aiStartY = GameConfig.Brick.aiStartY()
        for row in 0..<GameConfig.Brick.rows {
            for col in 0..<GameConfig.Brick.cols {
                let x = startX + CGFloat(col) * (GameConfig.Brick.width + GameConfig.Brick.gapX)
                let y = aiStartY + CGFloat(row) * (GameConfig.Brick.height + GameConfig.Brick.gapY)
                
                let brick = Brick(
                    position: CGPoint(x: x, y: y),
                    isPlayerBrick: false
                )
                aiBricks.append(brick)
            }
        }
        
        return (playerBricks, aiBricks)
    }
}